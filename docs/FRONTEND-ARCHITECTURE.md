# Kiến trúc BizConnect Mobile

Mobile phục vụ BUSINESS_OWNER, dùng Flutter và flutter_bloc.
Không có màn quản trị SA/AA/Staff, Riverpod hoặc Provider.

## Thư mục và luồng dữ liệu

- `main.dart`: khởi tạo API, storage, repository và ứng dụng.
- `app/`: composition, router, business shell và theme sáng/tối.
- `core/`: auth/session, network, storage, lỗi, định dạng, Bloc nền và widget dùng chung.
- `features/<feature>/data/`: adapter API, mapping JSON, cache và storage.
- `features/<feature>/domain/`: model Dart có kiểu và hợp đồng repository.
- `presentation/bloc/`: mỗi Bloc một file `x_bloc.dart`, event ở `x_event.dart` (part);
  state nằm cùng file bloc hoặc ở `x_state.dart` (part).
- `presentation/pages/`: màn hình, provider và điều hướng.
- `presentation/widgets/`: thành phần hiển thị của feature.

Luồng chuẩn là `presentation → domain ← data`. Domain không import Flutter.
Core và theme không import feature. Composition được phép biết adapter để tiêm phụ thuộc.
Mọi feature có API đều có hợp đồng repository ở domain; adapter (Api*, Iam*, Firebase*,
Secure*) nằm ở data và chỉ main.dart tạo. Trong lib, ngoài data và main.dart không import data.
Các model mới của Company/Membership/Payment/Support/AI parse response tại data.

Ngoại lệ hiện tại: một số factory JSON thuần Dart cũ của Community/Event/Networking/
Notification vẫn nằm cùng model domain. Không dùng ngoại lệ này để đưa Flutter hoặc
HTTP client vào domain.
Home chỉ tổng hợp dữ liệu Membership/Community/Event qua Bloc, không có API/storage
riêng nên không tạo thư mục data/domain rỗng.

## State và UI

Widget hiển thị state và gửi event (`bloc.add`); không tự tải server state bằng FutureBuilder.
Khi màn hình cần kết quả (mã vừa tạo, file tải về, link thanh toán, được phép đóng sheet), event
mang `Reply<R>` và màn hình chờ `bloc.ask(event)`; handler trả lời qua `event.settle`.
Callback chạy muộn (Timer, realtime, polling) gửi event bằng `add`, không giữ `Emitter`.
setState dành cho nhập liệu, tab, mở/đóng, controller, file picker và animation.
Closure một query trong BlocProvider.create là wiring cho LoadBloc/PagedBloc;
Bloc sở hữu loading/error/retry/paging. Không gọi closure trực tiếp từ build.
Quy trình nhiều bước và tổng hợp Home có Bloc riêng.
State mới trả model cụ thể; không giữ raw JSON để widget đọc khóa.
Map cục bộ từ model cho form metadata/RecordFacts và map input command được phép dùng.

## Thành phần dùng chung

- `core/bloc/`: LoadBloc, PagedBloc, CommandBloc, SubmissionBloc cùng state/event; `bloc_reply.dart`
  (`Reply`, `ask`). Feature import trực tiếp từ `core/bloc`, không re-export qua API feature.
- `core/models/page_slice.dart`: hợp đồng phân trang.
- `core/widgets/d/`: widget D; d_list.dart là entry point tương thích.
- `record_widgets.dart`: hiển thị bản ghi theo metadata.
- `status_palette.dart`: sắc thái trạng thái, giữ biến thể word/dot/support.
- `d/chat_bubble_frame.dart`: khung hội thoại, nội dung thuộc từng feature.
- `company_mark.dart`: ảnh/chữ viết tắt thuần hiển thị; CompanyAvatar tải logo qua cache/Bloc.
- `core/utils/date_format.dart`: tiền và các biến thể lịch/thời gian Việt Nam.
- `core/network/request_id.dart`: mã yêu cầu chống gửi trùng.

## Tích hợp feature và route

Dùng `<feature>/<feature>_api.dart` cho route/state/widget nhúng công khai.
Không import trực tiếp page/widget nội bộ của feature khác.
Các export facade cũ còn được dùng giữ vai trò tương thích, không sao chép logic.
Route ở *_routes.dart; hằng đường dẫn ở *_paths.dart hoặc *_route_paths.dart.
Giữ redirect /welcome và /networking/connections/history cho liên kết cũ.

## Ranh giới phải giữ

API qua Gateway; dùng endpoint/query/body đã kiểm chứng trong contracts/openapi/.
Token và payment attempt dùng secure storage; không đưa secret vào source/log.
Payment lưu request id trước POST; quay về từ PayOS không chứng minh đã thanh toán.
Support phản hồi lần lượt, retry cùng id và kết thúc sau RESOLVED.
Giữ design D, dữ liệu, chữ, nền chuyển động chưa đăng nhập và nút sáng/tối.
Backend quyết định quyền và trạng thái chính thức; frontend hỗ trợ trải nghiệm.
