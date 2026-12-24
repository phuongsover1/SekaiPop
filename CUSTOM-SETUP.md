# Cài bản fork này trên máy mới

Fork này khác SekaiPop gốc ở các điểm:

- Wallpaper có thêm nguồn **Alpha Coders** (category, random, xem nhiều nhất tuần/tháng).
- **Spotify được ưu tiên** hơn các trình phát khác, cả ở widget lẫn phím media.
- Nút cập nhật trên bar chạy **`cachy-update`** (không phải CachyOS thì cần tự cài gói `cachy-update`).
- Mở máy là có sẵn **kitty** trong scratchpad `Super + F1` (`Super + Shift + F1` mở thêm).
- **Spotify** luôn mở trong scratchpad `Super + F3` (chưa chạy thì phím này mở luôn).
- Cheatsheet có thêm mục **Kitty** (phím tab và chia khung).
- Settings > Desktop có nút **xóa cursor đã import**.
- Trình chọn wallpaper có nút **Move to trash** (hoặc phím `Delete`, bấm hai lần): đưa ảnh/video trong thư mục vào thùng rác.
- Theme **fcitx5** đổi màu theo wallpaper (xem bước 5).
- Nút **power profile** trên bar: chuột trái chuyển tiến, **chuột phải chuyển lùi**.
- Settings > Desktop có mục **Spotify theme**: chọn theme cho app Spotify (qua Spicetify, xem bước 5c).
- **fcitx5 gõ được trong Spotify** nhờ file `spotify-flags.conf` ở thư mục ngoài cùng của fork (xem bước 5d).
- **Skwd-wall** (`Super + W`) chọn wallpaper/video, SekaiPop chỉ lấy màu Matugen từ đó (xem bước 5b).
- **Nút PredatorSense** (laptop Acer Predator) mở app Predator Linux. App nằm ở repo riêng [predator-linux](https://github.com/phuongsover1/predator-linux) (xem bước 5e); chưa cài app thì phím này không được gán.
- **Mic chỉ thu giọng nói** (khử vọng loa, lọc tạp âm) nằm ở thư mục `voice-mic/` ngoài cùng của fork (xem bước 5f).
- **Hẹn tắt máy** bằng `Super + Shift + End` hoặc lệnh `tatmay`, không bị lỡ vì máy tự ngủ trước (xem bước 5g).

Cần máy Arch / CachyOS / EndeavourOS. Các lệnh dưới đây chạy được cả trong fish lẫn bash.

## 1. Trên máy cũ: sao lưu cấu hình riêng (nếu còn)

Những thứ này **không có trong repo**:

```sh
sh -c 'cd ~ && { printf "%s\n" .config/sekaipop .config/hypr/custom .config/hypr/sekaipop_overrides.lua .local/share/sekaipop .local/state/sekaipop; grep -l "^Comment=Converted from a Windows cursor pack" .local/share/icons/*/index.theme | sed "s#/index.theme##"; } | tar -czf sekaipop-backup.tar.gz -T -'
```

Lệnh này lấy cả các **cursor đã import** (tự tìm, không cần ghi tên). Xem trong file nén có gì: `tar -tzf ~/sekaipop-backup.tar.gz`.

File nén chứa API key, đừng đưa lên GitHub hay gửi cho ai.

## 2. Cài SekaiPop từ fork

```sh
sudo pacman -S --needed git curl github-cli
curl -fsSL https://raw.githubusercontent.com/phuongsover1/SekaiPop/main/get.sh -o /tmp/sekaipop-get.sh
env SEKAIPOP_REPO=https://github.com/phuongsover1/SekaiPop.git bash /tmp/sekaipop-get.sh
```

Phải có `SEKAIPOP_REPO`, nếu không sẽ cài bản gốc. Cài như trên thì nút **Update now** cũng tự trỏ vào fork.

Khi được hỏi về Hyprland, chọn thay bằng cấu hình của SekaiPop (mặc định) để có phím media ưu tiên Spotify. Scratchpad nằm trong `hypr/custom/`, nên nếu máy đã có sẵn thư mục `custom/` thì file cũ của bạn được giữ.

## 3. Khôi phục cấu hình riêng

Bỏ qua nếu không có file sao lưu.

```sh
tar -xzf ~/sekaipop-backup.tar.gz -C ~
```

`monitors.lua` không nằm trong bản sao lưu vì phụ thuộc màn hình; trình cài đặt tự tạo file mới.

## 4. API key Alpha Coders

Bỏ qua nếu đã khôi phục ở bước 3. Lấy key trong tài khoản trên alphacoders.com, rồi dán vào file (một dòng duy nhất):

```sh
mkdir -p ~/.config/sekaipop
touch ~/.config/sekaipop/alphacoders.key
chmod 600 ~/.config/sekaipop/alphacoders.key
nano ~/.config/sekaipop/alphacoders.key
```

Giới hạn của key cá nhân: 30 request/phút, 500/ngày.

## 5. Theme fcitx5 theo màu wallpaper

Bỏ qua nếu không dùng fcitx5. Cần clone fork trước (lệnh `git clone` ở bước 6).

```sh
mkdir -p ~/.local/bin ~/.config/systemd/user ~/.config/fcitx5/conf
cp ~/SekaiPop-fork/fork/fcitx5/fcitx5-sekaipop-theme ~/.local/bin/
cp ~/SekaiPop-fork/fork/fcitx5/fcitx5-sekaipop-theme.path ~/SekaiPop-fork/fork/fcitx5/fcitx5-sekaipop-theme.service ~/.config/systemd/user/
cp -i ~/SekaiPop-fork/fork/fcitx5/classicui.conf ~/.config/fcitx5/conf/
systemctl --user daemon-reload
systemctl --user enable --now fcitx5-sekaipop-theme.path fcitx5-sekaipop-theme.service
```

Script đọc màu trong `~/.config/gtk-3.0/sekaipop-colors.css` rồi tạo theme `sekaipop` trong `~/.local/share/fcitx5/themes/`. Đổi wallpaper hay theme thì fcitx5 tự đổi theo.

Việc khởi động fcitx5 và biến môi trường nằm sẵn trong `hypr/custom/` của fork (`execs.lua`, `env.lua`). Máy đã có `~/.config/hypr/custom/` thì file cũ được giữ, hãy chép các dòng fcitx5 sang.

## 5b. Skwd-wall làm bộ chọn wallpaper, SekaiPop chỉ đổi màu

Bỏ qua nếu không dùng Skwd-wall. Cần `skwd-wall-v2` (AUR) và `skwd-walld` đang chạy. `Super + W` mở Skwd-wall (thay phím mở trình duyệt mặc định), đã nằm sẵn trong `hypr/custom/keybinds.lua`. Quy tắc `order` trong `hypr/custom/rules.lua` giữ video của Skwd-wall nằm dưới widget của SekaiPop.

Cầu nối gửi wallpaper vừa chọn trong Skwd-wall sang SekaiPop để SekaiPop chạy Matugen:

```sh
mkdir -p ~/.local/bin ~/.config/systemd/user
cp ~/SekaiPop-fork/fork/skwd-wall/skwd-sekaipop-bridge ~/.local/bin/
cp ~/SekaiPop-fork/fork/skwd-wall/skwd-sekaipop-bridge.service ~/.config/systemd/user/
chmod +x ~/.local/bin/skwd-sekaipop-bridge
systemctl --user daemon-reload
systemctl --user enable --now skwd-sekaipop-bridge.service
```

Tắt wallpaper của SekaiPop để nó không che video, rồi chọn theme **Wallpaper (matugen)** trong Settings:

```sh
qs -c sekaipop ipc call options set wallpaper.enabled false
```

Widget của SekaiPop chỉ hiện khi workspace không có cửa sổ (Focus Mode), đó là thiết kế của SekaiPop.

## 5c. Theme cho Spotify (Spicetify)

Bỏ qua nếu không dùng Spotify bản desktop. Mở **Settings > Desktop > Spotify theme** rồi chọn một theme; nếu Spotify đang mở thì khởi động lại nó để thấy thay đổi. Theme lấy từ github.com/spicetify/spicetify-themes, cần mạng ở lần mở đầu tiên.

Cần cài Spicetify:

```sh
paru -S spicetify-cli
```

Spicetify phải ghi được vào thư mục của Spotify. Nếu trang Settings báo không ghi được, chạy đúng lệnh `sudo chmod a+wr -R <thư mục Spotify>` mà nó hiện (shell không tự xin quyền root).

Chạy từ dòng lệnh: `qs -c sekaipop ipc call spotifytheme status` (hoặc `set <theme> [scheme]`, `revert` để trả Spotify về như ban đầu).

## 5d. fcitx5 trong Spotify

Bỏ qua nếu không dùng fcitx5 hay Spotify. Mặc định Spotify chạy qua XWayland nên không nhận fcitx5 (chỉ có `XMODIFIERS` và `QT_IM_MODULES` trong Hyprland là chưa đủ). File `spotify-flags.conf` ở thư mục ngoài cùng của fork cho Spotify chạy native Wayland với text-input-v3:

```sh
cp ~/SekaiPop-fork/spotify-flags.conf ~/.config/spotify-flags.conf
```

File này do script `/usr/bin/spotify` (gói AUR `spotify`) đọc, mỗi dòng là một flag; chạy thẳng `/opt/spotify/spotify` thì không có tác dụng. Tắt hẳn Spotify (`pkill spotify`) rồi mở lại để nạp flags. Nếu Spotify lỗi với flags này, xoá file đi, rồi thử đặt `GTK_IM_MODULE=fcitx` cho bản XWayland.

## 5e. Predator Linux (quạt, chế độ, đèn phím, pin)

Bỏ qua nếu không phải laptop Acer Predator. App nằm ở repo riêng: https://github.com/phuongsover1/predator-linux (repo private, cần đăng nhập đúng tài khoản GitHub).

```sh
gh auth login
gh repo clone phuongsover1/predator-linux ~/predator-linux
cd ~/predator-linux
./setup.sh
```

`setup.sh` sẽ hỏi có cài driver Linuwu-Sense không (cần cho đèn RGB); cài driver xong phải khởi động lại máy.

Nút PredatorSense được gán sẵn trong `hypr/custom/keybinds.lua` nhưng chỉ khi đã có app, nên cài xong chạy `hyprctl reload`. Máy đã có `~/.config/hypr/custom/` thì file cũ được giữ, hãy chép đoạn phím này sang.

## 5f. Mic chỉ thu giọng nói

Bỏ qua nếu mic không bị rè, vọng hay lẫn tạp âm.

```sh
cd ~/SekaiPop-fork/voice-mic
./setup.sh
```

Chỉnh âm lượng, độ lọc và cách gỡ: xem [voice-mic/README.md](voice-mic/README.md).

## 5g. Hẹn tắt máy

`shutdown +60` sẽ bị lỡ nếu máy tự ngủ trước giờ hẹn. `tatmay` chặn tự ngủ trong lúc chờ rồi mới tắt.

```sh
install -Dm755 ~/SekaiPop-fork/fork/tatmay/tatmay ~/.local/bin/tatmay
hyprctl reload
```

- `Super + Shift + End`: hẹn tắt sau 60 phút, bấm lần nữa để hủy. Phím này có trong cheatsheet (`Super + /`), mục Session.
- `tatmay 30`: hẹn 30 phút. `tatmay huy`: hủy.

Phím chỉ được gán khi đã cài lệnh. Máy đã có `~/.config/hypr/custom/` thì file cũ được giữ, hãy chép đoạn phím này sang.

## 6. Tự động gộp update của SekaiPop gốc vào fork

Đăng nhập GitHub (chọn HTTPS) và đặt tên, email cho các commit gộp:

```sh
gh auth login -h github.com
gh auth setup-git
git config --global user.name "Tên của bạn"
git config --global user.email "email-cua-ban@example.com"
```

Clone fork (clone đầy đủ, không dùng `--depth`) và thêm repo gốc:

```sh
git clone https://github.com/phuongsover1/SekaiPop.git ~/SekaiPop-fork
git -C ~/SekaiPop-fork remote add upstream https://github.com/Blapples/SekaiPop.git
```

Cài script đồng bộ và bật timer:

```sh
mkdir -p ~/.local/share/sekaipop-mods/fork ~/.config/systemd/user
cp ~/SekaiPop-fork/fork/sync/sync.sh ~/.local/share/sekaipop-mods/fork/
cp ~/SekaiPop-fork/fork/sync/sekaipop-fork-sync.service ~/SekaiPop-fork/fork/sync/sekaipop-fork-sync.timer ~/.config/systemd/user/
chmod +x ~/.local/share/sekaipop-mods/fork/sync.sh
systemctl --user daemon-reload
systemctl --user enable --now sekaipop-fork-sync.timer
```

## 7. Kiểm tra

```sh
systemctl --user start sekaipop-fork-sync.service
journalctl --user -u sekaipop-fork-sync.service -n 10 --no-pager
sh ~/.config/quickshell/sekaipop/scripts/system/update-check.sh info
```

- Log không có dòng lỗi.
- `remote=` là `https://github.com/phuongsover1/SekaiPop.git`.
- Mở trình chọn wallpaper, thấy nút **Alpha Coders**.

## Dùng hằng ngày

- Timer chạy sau khi đăng nhập và mỗi 3 giờ. Có bản mới thì gộp vào fork, bạn cài bằng **Settings > About / Update > Update now**.
- Update now chỉ cập nhật shell. Thay đổi về cấu hình Hyprland (gồm phím media) chỉ áp dụng khi chạy lại bước 2.
- Muốn sửa tính năng: sửa trong `~/SekaiPop-fork`, commit, push, rồi bấm Update now. Sửa thẳng trong `~/.config/quickshell/sekaipop` sẽ mất ở lần update sau.

## Khi báo xung đột

```sh
cd ~/SekaiPop-fork
git pull --ff-only origin main
git fetch upstream
git merge upstream/main
# sửa các file bị đánh dấu xung đột
git add -A
git commit
git push origin main
```
