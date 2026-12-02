# MaxDesk – Mr. Huỳnh

Phần mềm điều khiển máy tính từ xa (Windows ⇄ macOS). Dựa trên [RustDesk](https://github.com/rustdesk/rustdesk) (AGPL-3.0).

## Tải về cài lần đầu

| Hệ điều hành | Link tải |
|---|---|
| Windows 10/11 64-bit | [MaxDesk-Windows-x64.exe](https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/MaxDesk-Windows-x64.exe) |
| Windows ARM64 | [MaxDesk-Windows-ARM64.exe](https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/MaxDesk-Windows-ARM64.exe) |
| macOS chip Apple M | [MaxDesk-macOS-AppleSilicon.dmg](https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/MaxDesk-macOS-AppleSilicon.dmg) |
| macOS Intel | [MaxDesk-macOS-Intel.dmg](https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/MaxDesk-macOS-Intel.dmg) |

## macOS: mở lần đầu

MaxDesk chưa được Apple ký xác nhận nên lần mở đầu macOS sẽ chặn ("không thể mở", "Apple không thể kiểm tra", "bị hỏng"). Cách cài nhanh nhất: mở **Terminal**, dán dòng sau rồi Enter (tự tải đúng bản chip M hoặc Intel, cài vào Applications và mở):

```
curl -fsSL https://raw.githubusercontent.com/alltoolsmax/MaxDesk/main/install-mac.sh | bash
```

Hoặc nếu đã kéo MaxDesk vào Applications:

```
xattr -dr com.apple.quarantine /Applications/MaxDesk.app && open /Applications/MaxDesk.app
```

Không dùng Terminal: mở MaxDesk một lần (bấm "Xong"), vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, bấm **Vẫn mở** cạnh dòng MaxDesk, nhập mật khẩu máy. Chỉ cần làm 1 lần; các bản cập nhật sau tự cài.
Sau đó cấp quyền **Ghi màn hình** và **Trợ năng** cho MaxDesk để máy khác điều khiển được.

## Cập nhật tự động

Phần mềm tự kiểm tra bản mới khi mở và mỗi 6 giờ, tải bộ cài, kiểm tra SHA-256 rồi cài.

| Tệp | Link cố định |
|---|---|
| Thông tin bản mới nhất (mọi nền tảng) | https://github.com/alltoolsmax/MaxDesk/releases/download/nightly/latest.json |
| Tất cả file | https://github.com/alltoolsmax/MaxDesk/releases/tag/nightly |

© 2026 Huỳnh Xuyên Sơn (Mr. Huỳnh) · mrhuynh.net
