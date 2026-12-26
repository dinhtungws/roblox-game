# Lôi Ấn · 11 Audio

Bản phối gốc cho video Vực Gương 18 giây, 30 fps. Không import sample, nhạc ngoài, âm thanh video tham khảo hoặc plugin. Vai 11 tự tổng hợp bằng Python và NumPy cho dự án Blade Hunt. Chưa đăng asset, chưa thay đổi âm trong game.

- LoiAn.wav · 864.000 mẫu/kênh, stereo PCM16 48 kHz. Đồng bộ F000 ở mẫu 0.
- Cues.csv · một khung hình bằng 1.600 mẫu, đánh số từ 0. Các nhát kiếm F054, 084, 180, 213, 270 và 396. Đỡ F124. Khoảng hụt âm F436–441. Khóa kim loại F442. Nổ F443, áp suất F446. Giọt sáng F523.
- synth.py · script tái tạo từ seed cố định. Python 3.12 với NumPy 2.5.5. Chạy python -X utf8 synth.py.
- PASS · peak -1,82 dBFS, FFmpeg ebur128 true peak -1,8 dBTP, integrated -15,6 LUFS, RMS khoảng lặng -59,27 dBFS. Marker tính theo vị trí sample, chưa đo độ trễ sau encode video.
- Chưa thử trên tai nghe hoặc loa điện thoại. Không áp dụng giới hạn voice runtime vì đây là bản mix video. Rollback bằng thay track hoặc bỏ audio khi mux video.
