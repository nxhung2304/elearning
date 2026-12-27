## Related
- [Original issue](../api-course-detail-and-enroll.md)
- [Plan](./implement.md)

# Testcases #80: user bị khoá nhận 401 chuẩn

Test tự động (3 trạng thái bị khoá ở chi tiết course và enroll, `suspended` ở danh mục, danh sách course, sign-out), cần database test:
`DATABASE_URL=postgres://localhost/elearning_test bin/rails test test/integration/api/v1`

## Chuẩn bị
- Chạy `make dev` trong thư mục repo đang checkout branch này (database đã `bin/rails db:seed`).
- Tài khoản seed, mật khẩu `password`: `admin@example.com` (web), `student.busy@example.com` (bị khoá trong test).
- "Khoá user": vào `http://localhost:3000/users` bằng admin, sửa `student.busy@example.com`, chọn status `suspended`, lưu.
- "Mở khoá": như trên, chọn `active`. Làm trước mỗi case.

Lệnh đăng nhập (chạy khi user đang `active`, cùng terminal với các lệnh sau):

```bash
LOGIN=$(curl -s -X POST http://localhost:3000/api/v1/auth/sign_in -d email=student.busy@example.com -d password=password)
ACCESS=$(echo "$LOGIN" | jq -r .access_token); REFRESH=$(echo "$LOGIN" | jq -r .refresh_token)
COURSE=$(curl -s http://localhost:3000/api/v1/courses -H "Authorization: Bearer $ACCESS" | jq '.data[0].id')
```

## Cần chạy tay

- [ ] 1. Mở course khi đã bị khoá: đăng nhập, khoá user, rồi chạy lệnh dưới (hoặc mở một course trên app mobile đã đăng nhập).
  Đạt: `401` và body `{"errors":[{"code":"unauthorized","message":"Unauthorized"}]}`.

```bash
curl -i http://localhost:3000/api/v1/courses/$COURSE -H "Authorization: Bearer $ACCESS"
```

- [ ] 2. `reset_password` cho user bị khoá, có và không gửi access token: đăng nhập, khoá user, chạy khối lệnh dưới.
  Đạt: cả hai lần trả cùng kết quả `200` "Password updated successfully.".

```bash
for AUTH in "Authorization: Bearer $ACCESS" "X-No-Token: 1"; do
  RESET=$(bin/rails runner 'print User.find_by!(email: "student.busy@example.com").send(:set_reset_password_token)')
  curl -i -X POST http://localhost:3000/api/v1/auth/reset_password -H "$AUTH" \
    -d reset_password_token="$RESET" -d password=password -d password_confirmation=password
  echo
done
```

- [ ] 3. Sign-out khi bị khoá không thu hồi refresh token: đăng nhập, khoá user, chạy lệnh sign-out, mở khoá, chạy lệnh refresh.
  Đạt (hành vi có sẵn): sign-out trả `401`, refresh sau khi mở khoá vẫn trả token mới.

```bash
curl -i -X DELETE http://localhost:3000/api/v1/auth/sign_out -H "Authorization: Bearer $ACCESS" -d refresh_token="$REFRESH"
```

```bash
curl -i -X POST http://localhost:3000/api/v1/auth/refresh -d refresh_token="$REFRESH"
```

- [ ] 4. Log không phân biệt user bị khoá với sai token: làm lại case 1, rồi chạy lệnh dưới.
  Đạt (ghi nhận rủi ro): log không ghi lý do khoá, muốn biết phải xem status trong trang quản trị.

```bash
tail -n 40 log/development.log
```

Che lỗi warden khác: chưa test được, `User` chưa bật tính năng Devise nào gây ra. Khi bật thì thêm test API cho ca đó.
