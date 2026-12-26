# MOBILE-FLIGHT · Gameplay 08

HuntCutsceneController.luau — Selecting chỉ đọc bàn phím khi bay ngang. Đã bổ sung Humanoid.MoveDirection trên thiết bị cảm ứng, giữ ưu tiên bàn phím và giới hạn tốc độ. Không đổi API, asset hoặc server.

PASS trên Windows cho StyLua, Selene và Rojo build HuntDice.rbxl. Chưa chơi thử vì Studio chưa kết nối. Cần kiểm tra trên điện thoại ngang và dọc xem cần Roblox có nhận chạm khi camera Scriptable hay không.

Vào Hunt, đợi chọn thú, kéo cần bốn hướng và chéo, giữ đồng thời ALT+/ALT-, thả cần. Mong đợi bay theo hướng kéo, đổi độ cao độc lập, giảm tốc về đứng yên. Thoát và săn lại, kiểm tra WASD trên PC.

Hoàn tác bằng cách bỏ flightHumanoid và nhánh cảm ứng, khôi phục điều kiện horizDir.Magnitude > 0.01 rồi build lại. Place đối chiếu là HuntDice-before-mobile-flight.rbxl.
