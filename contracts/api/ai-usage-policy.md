# Hợp đồng sử dụng AI theo lượt

## Ngôn ngữ trợ lý tài liệu

- Câu hỏi và phần giải thích dùng tiếng Việt, có thể chứa tên riêng và thuật ngữ tiếng Anh. Tên, nội dung và trích đoạn của tài liệu giữ ngôn ngữ gốc.
- HTTP 422 `AI_ASSISTANT_VIETNAMESE_REQUIRED` yêu cầu sửa câu hỏi bằng tiếng Việt. Mã được giữ nguyên qua SSE.
- HTTP 422 `AI_ASSISTANT_SENSITIVE_REQUEST`: yêu cầu lấy trực tiếp giá trị như mật khẩu, mã xác thực, số căn cước hoặc khóa truy cập. Mobile hiển thị hướng dẫn bảo mật. Mã được giữ qua SSE và giao diện không gửi lại cùng câu hỏi.
- Đây là lỗi đã xác định, không tự gửi lại cùng câu hỏi; giữ nội dung để chỉnh sửa và giữ cơ chế hoàn lượt hiện có. Không xóa hội thoại hoặc tài liệu cũ.
- Trợ lý kiểm tra quyền, trạng thái và phiên bản nguồn khi đọc tài liệu. Tên hoặc thuật ngữ lạ trong câu hỏi có thể cần bổ sung vào danh mục.

## Gói và chu kỳ

- Số câu hỏi AI mỗi tháng do AA đặt trong từng gói hội viên (`aiQuestionsPerMonth`, bắt buộc; 0 là không cho dùng) và do Company thực thi. Gói nền tảng chỉ bật/tắt Trợ lý AI bằng `AI_ACCESS`, không có số lượt.
- `AI_ANALYSES_PER_MONTH` do AI thực thi: lượt **AI giải thích** mức độ tham gia của hiệp hội/tháng. Thao tác Tính điểm bằng quy tắc/ML không tính lượt.
- `AI_ACCESS` không kèm hạn mức; `ADVANCED_ANALYTICS` yêu cầu lượt AI giải thích là số nguyên không âm, 0 tắt phần giải thích và vẫn cho tính điểm quy tắc/ML. Thiếu cấu hình không có nghĩa là không giới hạn. SA phải cấu hình đủ hạn mức cho các tính năng được chọn.
- Lượt theo tháng tính lại từ 00:00 ngày 1 (giờ Việt Nam) và khi một kỳ gói đã thanh toán bắt đầu: mua, đổi gói hoặc tham gia lại thì tính lại ngay; gia hạn sớm chỉ tính lại khi kỳ mới bắt đầu. Quyền lợi `AI_ASSISTANT_QUESTION` dùng số của phiên bản gói hội viên đã mua; hiệp hội không có `AI_ACCESS` thì hạn mức là 0.
- Company giữ ledger câu hỏi chống lặp và hoàn lại lượt khi lỗi, hủy hoặc không có bằng chứng. Quá dài bị chặn trước khi giữ lượt.
- AI đếm execution `engagement.analysis` thành công với `resolution_kind=PROVIDER`; đang chạy chỉ chiếm chỗ chống vượt hạn mức đồng thời. Thất bại/hủy/cache không tính lượt. Không tạo bảng đếm mới.

## Model và cấu hình máy chủ

SA quản lý provider/model và chọn một CHAT, một EMBEDDING dùng chung, không cấu hình qua gói. Không có API usage-policy hoặc màn hình/ngân sách chỉ xem. Lựa chọn model dùng ai_runtime_models, có expectedVersion để chặn tab cũ.

Giá trị máy chủ: STANDARD (đủ ý, chỉ theo tài liệu, có nguồn), câu hỏi tối đa 2000 ký tự, cache 86400 giây, B2B 10 lần/doanh nghiệp/phút. Trí nhớ tối đa 6 tin/2000 ký tự chỉ dùng hiểu câu hỏi nối tiếp; không xóa lịch sử hiển thị. Lỗi kết nối an toàn được thử lại cùng model tối đa một lần trước khi phát nội dung; không tự đổi model.

Mobile vẫn đọc maxQuestionChars và lượt hỏi từ membership-benefits, chặn quá dài và giữ nháp khi lỗi; không mặc định có quyền khi thiếu dữ liệu. AI_CONFIGURATION_INVALID là lỗi cấu hình máy chủ; AI_USAGE_LIMIT_NOT_CONFIGURED là thiếu quyền lợi gói. Quyền, quota, ledger chống trùng và hoàn lượt giữ nguyên.

Cache chỉ dùng chung cho cùng tenant, quyền xem, nội dung/phiên bản nguồn, model/prompt và cấu hình hiệu lực. Câu hỏi theo ngữ cảnh không dùng chung. Thay nguồn/quyền/model thì cache cũ không dùng được. Chat, B2B và MF06 có phạm vi quyền riêng. Lịch và chu kỳ nghiệp vụ theo Việt Nam UTC+7, thời điểm lưu/API theo UTC.

Đổi embedding cần xác nhận lập lại chỉ mục trong nền; vector cũ được giữ riêng và không trộn vào không gian mới. Trong lúc chờ, tìm từ khóa và đọc tài liệu vẫn hoạt động. Không có cơ chế chọn model theo gói hoặc tự gán thêm lượt.
