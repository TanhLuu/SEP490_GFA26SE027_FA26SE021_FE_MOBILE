# Hồ sơ doanh nghiệp — 16/10/2026

- Company giữ tên pháp lý, tên hiển thị, mã số thuế, ngày thành lập, giới thiệu, logo; email, phone, address bắt buộc trong thao tác tạo/sửa hồ sơ. Dữ liệu cũ thiếu thông tin vẫn đọc được và giao diện ghi “Không có”. Email/số điện thoại doanh nghiệp khác email/số điện thoại tài khoản IAM.
- OwnerProfile: `{company,industries}`. `PUT /api/companies/{id}` nhận `{displayName,email,phone,address,foundedDate,description,logoObjectKey,version}`; không cho sửa tên pháp lý, mã số thuế hoặc trạng thái hệ thống.
- Đã bỏ bảng/entity/API CRUD CompanyContact, ProductService và CompanyVisibilityPolicy; không còn loại/nhãn liên hệ hoặc cấu hình phạm vi hồ sơ. Bài đăng Muốn Mua/Muốn Bán của B2B vẫn được giữ.
- PublicProfile: `{company,industries}` chỉ có định danh giới thiệu của Company ACTIVE; không trả mã số thuế, tên pháp lý, email, phone, address, tài khoản hay giấy tờ. Quyền thành viên/gói/truy cập B2B vẫn kiểm tra ở BE.
- IndustryView: `{industryId,code,name}`. PUT/DELETE `/api/companies/{id}/industries/{industryId}` nhận `{version}`; không còn ngành chính/phụ.
- SA có một trang Doanh nghiệp, hai tab Đã duyệt / Hồ sơ đăng ký. Chi tiết company và hồ sơ dùng cùng giao diện: thông tin, giấy tờ, xét duyệt, lịch sử theo mốc. Không có nút kiểm tra quyền thủ công; IAM vẫn là nguồn quyết định quyền Business.
- SA xem giấy tờ inline qua GET `/api/admin/business-registrations/{id}/documents/{documentId}/view`; kiểm tra quyền và scope, nosniff/sandbox, chỉ định dạng được phép. Không có nút tải xuống tại SA. Không thể cam kết ngăn người có quyền xem sao chép tài liệu bằng trình duyệt.
- Tên người đại diện lấy từ IAM: SA dùng GET `/iam/api/admin/companies/{companyId}/owners` với `iam.accounts.read` @ PLATFORM; AA dùng accounts từ hồ sơ hội viên; Business dùng tài khoản đang đăng nhập. Không tạo lại entity/chức danh đại diện riêng.
- Company snapshot sang B2B không còn profile_visibility (protobuf field 5 reserved); snapshot sang AI không còn products (field 11 reserved). B2B dùng profile3 version để đồng bộ lại; không gửi email/phone/address vào AI.
- Migration Company chuyển EMAIL/PHONE/ADDRESS hiện có trước khi drop bảng; dừng nếu dữ liệu mâu thuẫn hoặc không thể chuyển an toàn. Migration B2B/AI chỉ làm sạch projection sinh lại được, giữ bài đăng/kết nối/lịch sử nghiệp vụ.
- Gateway Company prefix: `/company-membership`; API tự tải giấy tờ của Business được giữ.

QR danh thiếp: POST `/b2b-networking/api/b2b/business-cards/resolve` chỉ nhận `{qrToken}`. Tenant không còn dùng để kiểm tra phạm vi hồ sơ. Khi gửi yêu cầu kết nối, `tenantId` vẫn bắt buộc và BE kiểm tra tư cách hội viên/gói của hai bên.

## Hồ sơ cần bổ sung và xóa giấy tờ — 17/10/2026

- SA chỉ nhận xét duyệt, duyệt hoặc yêu cầu bổ sung. POST `/api/admin/business-registrations/{id}/reject` đã được gỡ.
- Hồ sơ đăng ký không còn trạng thái REJECTED. UNDER_REVIEW chỉ còn để đọc lịch sử cũ. Quyết định gia nhập hiệp hội của AA không thay đổi.
- DELETE `/api/business-registrations/{id}/documents/{documentId}`, JSON `{version}`, trả 204. Chỉ applicant của hồ sơ được xóa khi DRAFT hoặc NEED_MORE_INFO; Company phải PENDING_VERIFICATION.
- BE kiểm tra phiên bản hồ sơ, quyền sở hữu và document thuộc đúng hồ sơ. Xóa cập nhật phiên bản/thời điểm hồ sơ; tệp vật lý chỉ được dọn sau khi DB commit và không còn tham chiếu trong hồ sơ.
- Đã gửi/đang xét duyệt/đã duyệt không được xóa giấy tờ. Xóa giấy chứng nhận không bỏ qua điều kiện gửi lại: phải tải giấy hợp lệ lên và BE kiểm tra lại nội dung tệp.

## Một tài khoản — một hồ sơ doanh nghiệp (17/10/2026)

- POST `/api/business-registrations`: chỉ tạo khi applicant chưa có hồ sơ ở bất kỳ trạng thái nào. BE khóa transaction theo account trong PostgreSQL rồi kiểm tra lại; tạo trùng trả 409 `REGISTRATION_ALREADY_EXISTS`, không thêm Company/BusinessRegistration.
- Web/Mobile mở hồ sơ hiện có để sửa/bổ sung. Không hiện form/nút tạo khi danh sách hiện có hồ sơ hoặc chưa tải được danh sách. DB cũ có hồ sơ trùng được giữ để đối soát, không tự xóa; nộp/duyệt bị chặn bằng 409 `REGISTRATION_ACCOUNT_CONFLICT` đến khi dữ liệu được xử lý có chủ đích.
- Các trường bắt buộc (trim trước khi lưu): mã số thuế; tên pháp lý và tên hiển thị (2–255 ký tự); email (tối đa 320 ký tự, đúng định dạng); điện thoại (đúng 10 chữ số, bắt đầu bằng 0, không dấu + hoặc dấu phân cách); địa chỉ (5–500 ký tự); ngày thành lập (01/01/1900 đến hôm nay theo giờ Việt Nam); giới thiệu (10–4.000 ký tự).
- Mã số thuế gồm 10 chữ số, hoặc 13 chữ số của đơn vị phụ thuộc (chi nhánh) dạng `0123456789-001`; dấu `-` có thể bỏ khi nhập, hệ thống luôn lưu dạng có dấu `-` và giữ số 0 đầu. Mã mới nhập hoặc mã thay đổi phải đúng chữ số kiểm tra (chữ số thứ 10 = 10 − (tổng 9 chữ số đầu nhân lần lượt 31, 29, 23, 19, 17, 13, 7, 5, 3) mod 11) và 3 số cuối từ 001 đến 999; sai trả 400 `COMPANY_TAX_ID_INVALID`. Mã đã lưu trước đó không bị kiểm tra lại khi không đổi. Mã trùng (so trên toàn bộ mã) trả 409 `COMPANY_TAX_ID_IN_USE`. Super Admin có thể tra cứu thông tin công khai của cơ quan thuế qua `GET /api/admin/companies/tax-registry/{taxId}` để đối chiếu; kết quả chỉ để tham khảo, không chặn việc duyệt.
- Ký tự điều khiển bị từ chối; riêng giới thiệu cho phép xuống dòng và tab. Tham chiếu logo là nội bộ/tùy chọn, không bắt người dùng điền mã tệp.
- BE kiểm tra trên create, edit, submit/resubmit, approve và sửa profile đã duyệt. Hồ sơ cũ thiếu thông tin phải bổ sung trước khi nộp/duyệt; SA yêu cầu bổ sung trên chính hồ sơ đó. Giấy tờ bắt buộc theo danh mục do SA cấu hình; kiểm tra quyền/phiên bản vẫn giữ nguyên.
- Migration `20261017010358_OneRegistrationPerApplicant` thêm unique index `UX_BusinessRegistration_ApplicantAccount` trên `BusinessRegistration.applicant_account_id`. DB cũng chặn một tài khoản tạo hồ sơ thứ hai, kể cả khi bypass rào application; BE trả 409 `REGISTRATION_ALREADY_EXISTS`. Migration không tự xóa hồ sơ: DB khác có dữ liệu trùng phải đối soát trước khi áp dụng.

## Đơn giản hóa đăng ký — 10/11/2026

DRAFT → SUBMITTED → APPROVED hoặc NEED_MORE_INFO; NEED_MORE_INFO → SUBMITTED sau bổ sung. SA duyệt hoặc yêu cầu bổ sung trực tiếp khi SUBMITTED. Chỉ DRAFT/NEED_MORE_INFO được sửa. UNDER_REVIEW chỉ còn trong lịch sử, không thuộc hàng chờ.
