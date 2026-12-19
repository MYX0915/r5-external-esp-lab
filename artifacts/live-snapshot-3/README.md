# 离线实体快照

抓取时间：2026-12-08T22:59:11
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
prop_survival                      239
prop_dynamic                       93
model-only                         69
prop_loot_grabber                  36
script:fakebox                     36
prop_door                          27
zipline_end                        22
zipline                            20
breachable_glass                   19
weaponx                            10
info_target_clientside             9
ambient_generic                    8
prop_script                        7
trigger_slip                       7
info_particle_system               6
trigger_no_object_placement        6
trigger_out_of_bounds              4
trigger_cylinder_heavy             3
npc_dummie                         3
viewmodel                          3
vortex_sphere                      3
prop_arsenal                       2
trigger_hurt                       2
worldspawn                         1
player                             1
sky_camera                         1
ziprail                            1
info_target                        1
player_waypoint                    1
script:charge_pylon_mover          1
first_person_proxy                 1
predicted_first_person_proxy       1
breachable_glass_manager           1
script:wind_21726                  1
script:wind_15584                  1
script:char_sel_light_rim_r        1
script:char_sel_light_fill         1
script:char_sel_light_rim_l        1
script:char_sel_light_key          1
script:scene_capture_room_0_light_1 1
script:scene_capture_room_0_light_0 1
script:scene_capture_room_1_light_1 1
script:scene_capture_room_1_light_0 1
script:scene_capture_room_0_light_2 1
script:scene_capture_room_0_light_3 1
script:scene_capture_room_2_light_2 1
script:scene_capture_room_2_light_1 1
script:scene_capture_room_1_light_2 1
script:scene_capture_room_1_light_3 1
script:scene_capture_room_2_light_0 1
script:scene_capture_room_2_light_3 1
titan_cockpit                      1
viewmodel_attachment_model         1
```

## 适用边界（结论强度）

- 只能对**本快照**、**0x1610 字节范围**、**4 字节对齐的 float32 三元组**下结论
- 不能排除父实体变换、间接指针链、块压缩/量化编码、其他类型（double/int16 定点）
- 未命中 ≠ 不存在，只能记为「证据不足」
