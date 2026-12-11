# 离线实体快照

抓取时间：2026-12-08T17:11:03
模块基址：0x7FF794C60000
关卡：mp_rr_canyonlands_staging_mu1
对象大小：0x1610

## 目录

```
manifest.json        元信息 + 每个实体的 index/addr/sig/script/model/sha256
entities/*.bin       实体对象原始字节（每个 0x1610）
static/markers.json  静态刷点表（配准参照，183 个参考点）
```

## 分类统计

```
zipline_end                        22
zipline                            20
prop_loot_grabber                  15
prop_door                          9
prop_survival                      6
prop_dynamic                       4
worldspawn                         1
player                             1
sky_camera                         1
prop_arsenal                       1
ziprail                            1
info_target                        1
viewmodel                          1
player_waypoint                    1
```

## 适用边界（结论强度）

- 只能对**本快照**、**0x1610 字节范围**、**4 字节对齐的 float32 三元组**下结论
- 不能排除父实体变换、间接指针链、块压缩/量化编码、其他类型（double/int16 定点）
- 未命中 ≠ 不存在，只能记为「证据不足」
