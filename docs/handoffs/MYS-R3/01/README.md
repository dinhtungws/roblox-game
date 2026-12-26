# MYS-R3 và #92

Windows PC, Rojo MYS-R3-Portal92.rbxl, Studio Play cục bộ. Chưa publish. Anti #84 phụ trách ảnh. Model và aura được dựng theo World trước khi có sheet #84. Cổng trời và vòng triệu hồi dùng bộ MysteryPortalPack của Anti, sáu ảnh RGBA thu nhỏ cục bộ, không upload. Thiếu bộ nhớ ảnh thì còn khung 3D và beam.

PASS StyLua, Selene theo từng chủ file và Rojo. Bản QA đầu bị thiếu bộ nhớ mesh sau khi tải World. Bản Portal92 thu hồi mẫu chưa dùng, thử lại và có hình dự phòng riêng. Client tạo lần lượt 30 loài bằng MonsterFactory.Create theo nhóm 6/12/12, đủ 30 MeshPart models, PrimaryPart, MysteryAuraTarget và phẩm Mystery. Mẫu Comet Kitsune có hai MysteryRibbon di chuyển, bỏ tag thì hết MysteryOrbit. Server bản QA đầu đối chiếu 30 thu nhập, giá bán, thứ tự thưởng với hệ số cũ, 60 World riêng.

Gọi MysteryCutscene.Play trực tiếp bằng kết quả Comet Kitsune thử. Hoàn tất 10,06 giây, 8 marker, 5 SurfaceGui bật ở pha hạ xuống, 187 hạt theo ước tính của module. Skip 3,98 giây. Cả hai trả camera Custom, callback đúng một lần và không còn MysteryVFXStage. Portal92.jpg và SkyAltar.jpg là góc cận một phần lúc tạm dừng, HUD thử và góc camera thủ công, không đại diện khung hình Hunt hoàn chỉnh.

Chưa kiểm tra mobile thật, FPS, chuồng và cầm qua luồng inventory thật, tải toàn bộ World đồng thời, lưu cloud hay Hunt nhiều người. Hoàn tác bằng bản place cũ chưa ghi đè. Khi hoàn tác nguồn, khôi phục đồng bộ nhóm MYS-R3 ở Config, Shared, HuntService, BackpackController, VFXController, Modules/VFX và nguồn Blender theo bàn giao 04.
