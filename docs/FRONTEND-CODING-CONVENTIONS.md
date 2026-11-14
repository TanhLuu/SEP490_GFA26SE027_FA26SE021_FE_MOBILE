# Quy ước code Mobile

Đọc cùng FRONTEND-ARCHITECTURE.md và hợp đồng thật trong contracts/openapi/.

## Quy tắc

| Mã | Quy tắc |
|---|---|
| R1 | Server state, paging, lỗi và command do Cubit/Bloc quản lý; widget gọi method của Cubit. |
| R2 | data/domain/presentation theo trách nhiệm thực tế; domain không Flutter; response mới có model cụ thể. |
| R3 | Presentation dùng domain, data thực hiện hợp đồng; core/theme không import feature. Ngoại lệ hiện tại được mô tả trong kiến trúc. |
| R4 | File Dart ứng dụng tối đa 300 dòng, mục tiêu 200; build tối đa 80; một Cubit và state mỗi file. |
| R5 | Thành phần dùng nhiều nơi có một implementation; tham số hóa khác biệt cần giữ. |
| R6 | File snake_case khớp class chính; route/hằng đường dẫn thuộc feature. |
| R8 | flutter analyze phải báo No issues found. |
| R9 | Toàn bộ test pass; mỗi Cubit mới kiểm tra luồng chính và trường hợp lỗi. |
| R11 | Chỉ xóa sau khi kiểm tra ít nhất hai cách tìm và cả tham chiếu gián tiếp. |

R7/R10 không được định nghĩa trong kế hoạch làm sạch; không tự thêm yêu cầu dưới các mã đó.

## Widget và Cubit

- Tách build dài thành widget có ý nghĩa, không đổi thành hàm _buildXxx để né giới hạn.
- State/controller/animation có một chủ sở hữu, dispose tại nơi tạo.
- Đặt callback bất đồng bộ ở widget/State sống đủ lâu cho điều hướng sau await.
- Kiểm tra mounted/isClosed trước dùng context hoặc emit sau await.
- Widget dùng AppColors/AppTypography tĩnh phải theo dõi theme khi cần rebuild sáng/tối.
- Không gọi repository trong setState hoặc dùng FutureBuilder/StreamBuilder tải server state.
- Wiring một query cho generic Cubit trong provider là ngoại lệ đã mô tả trong kiến trúc;
  không đặt quy trình nghiệp vụ nhiều bước trong closure đó.
- Giữ loading/empty/error/retry/paging và nội dung cũ khi luồng hiện tại yêu cầu.
- Có thể dùng part cho nội bộ cùng thư viện; không thêm tầng/pattern chỉ để chia dòng.

## Model và adapter

- Response mới parse tại data, dùng đúng khóa/cấu trúc đã kiểm chứng.
- Model domain thuần Dart, không giữ raw response map để đưa ra widget.
- Giữ phân biệt null, thiếu giá trị, 0 và chuỗi rỗng khi hành vi phụ thuộc chúng.
- Form metadata/RecordFacts được phép dùng map cục bộ từ model có kiểu.
- Giữ request id, optimistic version, uncertain state và quy tắc phục hồi.
- Dùng API công khai của feature; không kéo page/widget riêng qua feature khác.

## Design D và feature mới

Dùng token trong app/theme/ và widget ở core/widgets/d/.
Tái sử dụng DHeaderPill, DListRow, DHeading, DDetailHeader, AppPanel, RecordCard,
CompanyMark, ChatBubbleFrame; giữ biến thể định dạng/màu có chủ đích bằng tham số.
Không thay bố cục, màu, chữ hoặc dữ liệu trong đợt tái cấu trúc.
Chạm tối thiểu 44×44 logical px; kiểm tra màn hẹp, text scale và bàn phím.

1. Đọc hợp đồng và ví dụ feature gần nhất.
2. Tạo model/hợp đồng ở domain, mapping/adapter ở data.
3. Tạo Cubit/state trong presentation/bloc rồi UI dùng state đó.
4. Đăng ký repository tại composition, route theo feature và public API khi có consumer.
5. Kiểm tra thành công/lỗi và hành vi quan trọng; chạy analyze, toàn bộ test và build phù hợp.
6. Đối chiếu máy thật khi có thiết bị/backend; ghi rõ phần chưa xác minh.

## Checkout đang sửa

Giữ thay đổi có sẵn; không reset/stash/clean hoặc ghi đè công việc agent khác.
Chỉ format file đã sửa: dart format -l 100 <files>.
Không tự đổi package/asset/API/route/hành vi ngoài phạm vi.
Không stage/commit/push, ghi DB hoặc restart/stop service khi chưa được yêu cầu.
Khi kế hoạch và hợp đồng mâu thuẫn, báo bằng chứng và xin quyết định; không tự đoán.
