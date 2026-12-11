import io

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\esp-dll\ovl.cpp"
s = io.open(p, encoding="utf-8").read()

# ---------- 在 DrvBatch 之前插入 IOCTL 快速通道 ----------
anchor = """static bool DrvBatch(const unsigned long long* addrs, const unsigned* lens,
                     int n, BYTE* const* outs, unsigned* got)
{
    if (n <= 0 || n > 128) return false;"""
new = r"""/* ================= IOCTL 快速通道 =================
 * 文件通道（sc_req.tmp -> sc_req.txt 轮询）单次往返 1~3ms（轮询已降到 1ms）；
 * IOCTL 直达驱动分发，往返约 0.05~0.2ms。
 * 设备由驱动在 shellcode 版本 3（-scv 3 -drvn mdump）下创建；
 * 打不开就自动退回文件通道，两条路行为一致。
 */

#define MDIO_MAGIC 0x4F49444DUL
#define MDIO_MAXOP 64
#define MDIO_CTL   0x222044UL

#pragma pack(push, 1)
struct MdIoReq {
    unsigned long long magic_count;   /* 低32=MAGIC 高32=Count */
    unsigned len[MDIO_MAXOP];
    unsigned long long addr[MDIO_MAXOP];
};
struct MdIoResp {
    unsigned magic;
    unsigned count;
    unsigned got[MDIO_MAXOP];
};
#pragma pack(pop)

static HANDLE g_ctl = INVALID_HANDLE_VALUE;
static bool   g_ctlTried = false;

static HANDLE CtlHandle()
{
    if (!g_ctlTried) {
        g_ctlTried = true;
        g_ctl = CreateFileW(L"\\\\.\\mdumpctl", GENERIC_READ | GENERIC_WRITE,
                            0, nullptr, OPEN_EXISTING, 0, nullptr);
        Log("ioctl device: %s", (g_ctl == INVALID_HANDLE_VALUE) ? "unavailable"
                                                                : "open");
    }
    return g_ctl;
}

static bool DrvBatchIO(const unsigned long long* addrs, const unsigned* lens,
                       int n, BYTE* const* outs, unsigned* got)
{
    HANDLE h = CtlHandle();
    if (h == INVALID_HANDLE_VALUE) return false;

    static MdIoReq  req;
    static BYTE     outBuf[8 + 4 * MDIO_MAXOP + 0x40000];
    MdIoResp* resp = (MdIoResp*)outBuf;
    BYTE*     data = outBuf + sizeof(MdIoResp);
    int done = 0;

    while (done < n) {
        int cnt = n - done;
        if (cnt > MDIO_MAXOP) cnt = MDIO_MAXOP;

        size_t need = 0;
        req.magic_count = ((unsigned long long)(unsigned)cnt << 32) | MDIO_MAGIC;
        for (int i = 0; i < cnt; i++) {
            req.addr[i] = addrs[done + i];
            req.len[i] = lens[done + i];
            need += lens[done + i];
        }
        if (sizeof(MdIoResp) + need > sizeof(outBuf)) return false;

        DWORD ret = 0;
        if (!DeviceIoControl(h, MDIO_CTL, &req, sizeof(req), outBuf,
                             (DWORD)(sizeof(MdIoResp) + need), &ret, nullptr))
            return false;
        if (ret < sizeof(MdIoResp) || resp->magic != MDIO_MAGIC) return false;

        size_t off = 0;
        for (int i = 0; i < cnt; i++) {
            unsigned g = resp->got[i];
            if (g > lens[done + i]) g = lens[done + i];
            got[done + i] = g;
            if (g && outs[done + i]) memcpy(outs[done + i], data + off, g);
            off += g;
        }
        done += cnt;
    }
    return true;
}

static bool DrvBatch(const unsigned long long* addrs, const unsigned* lens,
                     int n, BYTE* const* outs, unsigned* got)
{
    if (n <= 0 || n > 128) return false;
    if (DrvBatchIO(addrs, lens, n, outs, got)) return true;"""

assert s.count(anchor) == 1
s = s.replace(anchor, new)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("ioctl fast path inserted")
