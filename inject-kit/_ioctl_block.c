/* ================= IOCTL 快速通道（等价 KDU 的 DeviceIoControl 读链）=================
 * 现状：文件轮询 —— 用户态写 sc_req.tmp / MoveFileEx 成 sc_req.txt，
 *       驱动 Waiter 线程每 8ms 轮询一次，单次往返 8~16ms，
 *       把位置刷新卡在 20~30Hz（这就是「框总是慢 1~2 帧」的根因）。
 * 改进：加一个设备 + IOCTL，用户态同步调用直接进分发，
 *       单次往返 <1ms，一轮批量读可以做到 5ms，刷新追平进程内方案。
 *
 * 协议（METHOD_BUFFERED，输入输出共用 SystemBuffer）：
 *   in : MDIO_REQ { Magic, Count, Len[64], Addr[64] }
 *   out: MDIO_RESP{ Magic, Count, Got[64] } 紧跟各段数据
 * 只读，不写游戏内存（与现有纯只读约束一致）。
 */

#define MDIO_MAGIC   0x4F49444DU          /* 'MDIO' */
#define MDIO_MAX     64

typedef struct _MDIO_REQ {
    ULONG Magic;
    ULONG Count;
    ULONG Len[MDIO_MAX];
    U64   Addr[MDIO_MAX];
} MDIO_REQ;

typedef struct _MDIO_RESP {
    ULONG Magic;
    ULONG Count;
    ULONG Got[MDIO_MAX];
} MDIO_RESP;

#define MDIO_CTL_READ \
    CTL_CODE(FILE_DEVICE_UNKNOWN, 0x811, METHOD_BUFFERED, FILE_ANY_ACCESS)

static PDEVICE_OBJECT g_mdDev = NULL;

static NTSTATUS MdDevDispatch(PDEVICE_OBJECT dev, PIRP Irp)
{
    PIO_STACK_LOCATION sp = IoGetCurrentIrpStackLocation(Irp);
    PUCHAR buf = (PUCHAR)Irp->AssociatedIrp.SystemBuffer;
    ULONG inLen = sp->Parameters.DeviceIoControl.InputBufferLength;
    ULONG outLen = sp->Parameters.DeviceIoControl.OutputBufferLength;
    ULONG code = sp->Parameters.DeviceIoControl.IoControlCode;
    NTSTATUS st = STATUS_INVALID_PARAMETER;
    ULONG info = 0;

    UNREFERENCED_PARAMETER(dev);

    if (Irp->RequestorMode != UserMode && Irp->RequestorMode != KernelMode) {
        st = STATUS_ACCESS_DENIED;
        goto done;
    }
    if (code == IRP_MJ_CREATE || code == IRP_MJ_CLOSE) {
        st = STATUS_SUCCESS;
        goto done;
    }
    if (code != MDIO_CTL_READ || !buf ||
        inLen < sizeof(MDIO_REQ) || outLen < sizeof(MDIO_RESP))
        goto done;

    {
        MDIO_REQ* req = (MDIO_REQ*)buf;
        ULONG n, i, total = 0;
        U64   addrs[MDIO_MAX];
        ULONG lens[MDIO_MAX];
        PULONG got;
        PUCHAR data;
        PEPROCESS proc;

        if (req->Magic != MDIO_MAGIC || req->Count == 0 ||
            req->Count > MDIO_MAX)
            goto done;

        n = req->Count;
        /* 先把请求搬到栈上：稍后要覆盖同一块 SystemBuffer */
        for (i = 0; i < n; i++) {
            addrs[i] = req->Addr[i];
            lens[i] = req->Len[i];
            if (lens[i] > 0x100000) lens[i] = 0x100000;
        }

        proc = g_espProc;
        if (!proc) { st = STATUS_NOT_FOUND; goto done; }

        got = (PULONG)(buf + sizeof(ULONG) * 2);
        data = buf + sizeof(MDIO_RESP);

        for (i = 0; i < n; i++) {
            got[i] = 0;
            if (lens[i] == 0) continue;
            if (sizeof(MDIO_RESP) + total + lens[i] > outLen) continue;
            if (NT_SUCCESS(MemRead(proc, addrs[i], data + total, lens[i]))) {
                got[i] = lens[i];
                total += lens[i];
            }
        }
        ((PULONG)buf)[0] = MDIO_MAGIC;
        ((PULONG)buf)[1] = n;
        info = sizeof(MDIO_RESP) + total;
        st = STATUS_SUCCESS;
    }

done:
    Irp->IoStatus.Status = st;
    Irp->IoStatus.Information = info;
    IoCompleteRequest(Irp, IO_NO_INCREMENT);
    return st;
}

static NTSTATUS MdDevPass(PDEVICE_OBJECT dev, PIRP Irp)
{
    UNREFERENCED_PARAMETER(dev);
    Irp->IoStatus.Status = STATUS_SUCCESS;
    Irp->IoStatus.Information = 0;
    IoCompleteRequest(Irp, IO_NO_INCREMENT);
    return STATUS_SUCCESS;
}

static VOID MdDevCreate(PDRIVER_OBJECT D)
{
    UNICODE_STRING dn, sl, sddl;
    PDEVICE_OBJECT dev = NULL;
    NTSTATUS st;

    typedef NTSTATUS (*PFN_DEV_SECURE)(PDRIVER_OBJECT, ULONG, PUNICODE_STRING,
                                       DEVICE_TYPE, ULONG, PCUNICODE_STRING,
                                       LPGUID, PDEVICE_OBJECT*);
    UNICODE_STRING fn;
    PFN_DEV_SECURE pfn = NULL;

    RtlInitUnicodeString(&fn, L"IoCreateDeviceSecure");
    pfn = (PFN_DEV_SECURE)MmGetSystemRoutineAddress(&fn);

    RtlInitUnicodeString(&dn, L"\\Device\\mdumpctl");
    RtlInitUnicodeString(&sl, L"\\??\\mdumpctl");
    RtlInitUnicodeString(&sddl, L"D:(A;;GA;;;WD)");   /* 允许普通用户读写 */

    st = STATUS_UNSUCCESSFUL;
    if (pfn) {
        GUID guid = { 0x1F2E3D4C, 0x5A6B, 0x7C8D,
                      { 0x9E, 0x0F, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66 } };
        st = pfn(D, 0, &dn, FILE_DEVICE_UNKNOWN, FILE_DEVICE_SECURE_OPEN,
                 &sddl, &guid, &dev);
    }
    if (!NT_SUCCESS(st) || !dev) {
        st = IoCreateDevice(D, 0, &dn, FILE_DEVICE_UNKNOWN,
                            FILE_DEVICE_SECURE_OPEN, FALSE, &dev);
    }
    if (!NT_SUCCESS(st) || !dev) {
        KF("[mdump] device create failed 0x%X\n", (ULONG)st);
        return;
    }

    dev->Flags |= DO_BUFFERED_IO;
    dev->Flags &= ~DO_DEVICE_INITIALIZING;
    g_mdDev = dev;

    D->MajorFunction[IRP_MJ_CREATE] = MdDevPass;
    D->MajorFunction[IRP_MJ_CLOSE] = MdDevPass;
    D->MajorFunction[IRP_MJ_DEVICE_CONTROL] = MdDevDispatch;

    st = IoCreateSymbolicLink(&sl, &dn);
    KF("[mdump] device ready st=0x%X dev=%p\n", (ULONG)st, (PVOID)dev);
}
