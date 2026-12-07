import io

p = r"E:\Users\MYX\Desktop\test-game\上下文衔接.md"
add = """

### 9.17 「抬角卡顿/抬不到位」的两个真因（12-02 提交 aec4331 同款问题）

```
① nonce 门控用错了字段
   我用 shm->Tick 做「只在推送新帧注入一次」的门控，但当前跑的是 gen35 驱动，
   Tick 字段是 gen36 才写的（结构里占位），实测恒为 0 -> 门控永远命中「没变化」
   -> 一次都不注入。表现就是视角几乎不动。
   修复：改用 shm->Seq（每帧推送都会变，ESP 也靠它）。

② 内置骨骼扫描把驱动推送线程挤住了
   骨骼扫描每次请求要拷贝 256KB 堆，原来跑满（Sleep(1)）；
   实测驱动推送频率掉到 0~1Hz，瞄准自然一顿一顿。
   修复：扫描节流到 60ms/次，且「Shift+左键」瞄准期间完全暂停扫描。

③ 诊断日志
   按住键但准星不在敌方边框内时，日志会写
   "nade keys held, crosshair not on an enemy box"，用来区分
   「参数不对」和「根本没选到目标」。
```
"""
with io.open(p, "a", encoding="utf-8") as f:
    f.write(add)
print("doc ok")
