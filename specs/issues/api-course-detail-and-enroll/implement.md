## Related
- [Original issue](../api-course-detail-and-enroll.md)
- [Testcases](./testcases.md)

## Plan
**User bị khoá khi token còn hạn luôn nhận JSON `401 unauthorized` chuẩn của API, không còn nhận phản hồi của Devise.**

- **Nguyên nhân (đã xác nhận bằng source gem và test tạm):** Devise `throw :warden` khi user không active (`devise-5.0.4/lib/devise/hooks/activatable.rb:6-12`). Lệnh này vượt qua `rescue_from` của Grape, nên failure app của Devise trả lời thay API.
- **Hiện trạng:** không gửi `Accept: application/json` thì nhận 302. Có gửi (như app mobile) thì nhận 401 với body `{ "error": "..." }`. Cách sửa cho cùng một kết quả ở cả hai trường hợp.
- **Sửa ở đâu:** chỉ helper `current_user` trong `app/grape/api/base.rb`. Bắt `:warden` ngay tại đó và coi như không có user, để `authenticate!` trả body 401 sẵn có.
- **Cần chú ý khi viết:** `catch(:warden)` trả về Hash của lệnh throw, không phải `nil`. Phải gán `@current_user` bên trong block rồi trả `@current_user` sau block, nếu không user bị khoá sẽ lọt qua `authenticate!`.
- **Phạm vi ảnh hưởng:** mọi endpoint gọi `authenticate!` (danh mục, danh sách course, chi tiết course, enroll, sign-out). Đăng nhập web không đi qua helper này nên giữ nguyên.
- **`reset_password`:** gọi `current_user` nhưng không bắt buộc đăng nhập, và service không dùng user đó. Với user bị khoá gửi access token còn hạn kèm mã đặt lại mật khẩu hợp lệ:
  - Trước khi sửa: nhận 302, mật khẩu không đổi.
  - Sau khi sửa: nhận 200, mật khẩu đổi.
  - Không mở thêm quyền: cùng lần gọi đó mà không gửi access token thì hôm nay đã đổi được mật khẩu.
  - Đổi xong user vẫn không đăng nhập được vì còn bị khoá.
- **Sign-out:** user bị khoá nhận 401 trước bước thu hồi token, nên token chưa bị thu hồi. Hành vi này có sẵn từ trước, cách sửa chỉ đổi dạng phản hồi.

## Risks
Không có lựa chọn mới cần chốt. Đã chạy thử cách sửa bằng test tạm trên `main` (`d429063`), chưa sửa code trong repo:
- `inactive`, `suspended`, `deleted` nhận 401 JSON ở cả 5 endpoint cần đăng nhập, không tạo enrollment.
- Riêng `suspended` đã thử thêm với header `Accept: application/json`, kết quả giống nhau.
- User active và luồng đăng nhập web cho kết quả như trước.
- Toàn bộ test hiện có vẫn pass khi áp cách sửa.

## Steps
Theo các mục chưa tick trong [Implementation Checklist](../api-course-detail-and-enroll.md#implementation-checklist).
