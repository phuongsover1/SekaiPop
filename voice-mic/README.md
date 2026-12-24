# Mic chỉ thu giọng nói

Dành cho mic laptop bị rè, vọng tiếng loa hoặc lẫn tạp âm. Dùng PipeWire, không cần app chạy kèm:

mic gốc → khử vọng + lọc ồn (WebRTC, `mic_clean`) → chỉ giữ giọng nói (RNNoise, `mic_voice`)

Khi không ai nói, mic tự ngắt hẳn. Bộ lọc phân biệt giọng người với tạp âm, không nhận ra riêng giọng của bạn, nên người khác nói gần mic vẫn bị thu.

## Cài

```sh
cd ~/SekaiPop-fork/voice-mic
./setup.sh
```

Script tự tìm mic, cài gói `noise-suppression-for-voice` nếu thiếu (hỏi sudo), bật `filter-chain.service` để tự chạy khi đăng nhập và đặt mic ảo làm mặc định. Có nhiều mic thì chọn bằng `--mic <tên>`, xem tên bằng `pactl list short sources`.

## Chỉnh âm lượng mic gốc

Tiếng rè thường do mic gốc bị khuếch đại quá mức. Script không tự đổi âm lượng; đặt bằng:

```sh
./setup.sh --volume 37%
```

37% là mức dùng cho Acer Predator PHN16-71 (100% ở máy này là +20 dB, bị vỡ tiếng). Máy khác cần tự thử.

## Khi dùng

- Trong Discord, trình duyệt: chọn mic **Default** hoặc **Mic (chỉ giọng nói)**, và tắt lọc ồn, khử vọng của app.
- Phím tắt mic chỉ tắt mic ảo. Mic gốc và **Mic (khử vọng + lọc ồn)** vẫn bật, nên app nào chọn thẳng hai mic đó vẫn nghe được bạn.
- Mất chữ thì giảm `VAD Threshold (%)` (ví dụ 40), còn lọt tạp âm thì tăng (ví dụ 80). Sửa trong `70-voice-only.conf.in` rồi chạy lại `./setup.sh`.
- Dùng EasyEffects: để âm lượng "Easy Effects Source" ở 100%, và để nó theo mic mặc định.

## Gỡ

```sh
./setup.sh --remove
```
