import Foundation

/// Vietnamese (`vi`) UI translation catalog.
/// Keys are the canonical English strings so missing keys safely fall back to English.
/// Copy is tuned for macOS scannability, concise button widths, consistent terminology,
/// and natural Vietnamese phrasing.
enum LocalizationCatalogVI {
  static let strings: [String: String] = [
    // MARK: Navigation, Menu Commands & Sidebar
    "Overview": "Tổng quan",
    "Memory": "RAM",
    "CPU": "CPU",
    "Storage": "Dung lượng",
    "Startup disk": "Ổ đĩa khởi động",
    "Revive apps": "Khôi phục app",
    "Projects": "Dự án",
    "AI Advisor": "Trợ lý AI",
    "Settings": "Cài đặt",
    "Drives": "Ổ đĩa",
    "Browse": "Duyệt tệp",
    "Cleanup": "Dọn dẹp",
    "Reading drives…": "Đang đọc ổ đĩa…",
    "Multiple drives": "Nhiều ổ đĩa",
    "Drive unavailable": "Không đọc được ổ đĩa",
    "Close dashboard": "Đóng cửa sổ chính",
    "Tools": "Công cụ",
    "Emergency controls…": "Điều khiển khẩn cấp…",
    "Revive frozen app…": "Khôi phục app bị treo…",
    "Review storage cleanup": "Xem mục dọn dung lượng",
    "Nothing urgent": "Ổn định",
    "Memory is short": "Thiếu RAM",
    "Disk almost full": "Ổ đĩa gần đầy",
    "CPU is saturated": "CPU quá tải",
    "All responding": "Hoạt động tốt",
    "None running": "Không có tiến trình",
    "On-demand HITL": "Hỏi đáp theo yêu cầu",
    "%@ free": "Còn %@",
    "%@ used": "Dùng %@",
    "%@ free of %@": "Còn %@ / %@",
    "%d not responding": "%d không phản hồi",
    "%d leftover": "%d tiến trình sót",
    "%d leftovers": "%d tiến trình sót",
    "%d running · %@": "%d đang chạy · %@",

    // MARK: Pressure Evaluator & Tray
    "Memory and disk under pressure": "RAM và ổ đĩa đang quá tải",
    "Memory is the bottleneck": "RAM đang là nút thắt",
    "Disk reserve is the bottleneck": "Dung lượng dự phòng quá thấp",
    "Swap activity is rising": "Hoạt động swap đang tăng",
    "CPU is the bottleneck": "CPU đang quá tải",
    "Capacity available": "Tài nguyên ổn định",
    "All good": "Máy ổn định",
    "1 app not responding": "1 app không phản hồi",
    "%d apps not responding": "%d app không phản hồi",
    "%@ needs a look": "Cần xem %@",
    "Settings…": "Cài đặt…",
    "Check for updates…": "Kiểm tra cập nhật…",
    "More from BlitzReels": "App khác từ BlitzReels",
    "Stop monitoring and quit": "Dừng theo dõi và thoát",
    "Suggested": "Đề xuất",
    "%d cores": "%d nhân",
    "%@ cores": "%@ nhân",
    "Open %@": "Mở %@",
    "Using %@ for a while": "Đang dùng %@ liên tục",
    "Idle %@ · frees %@": "Rảnh %@ · giải phóng %@",
    "Frees %@ of memory": "Giải phóng %@ RAM",
    "See what you can free on Overview": "Xem các mục có thể dọn ở Tổng quan",
    "Free up space": "Giải phóng ổ đĩa",
    "Free up space before large downloads or builds.":
      "Giải phóng ổ đĩa trước khi tải tệp lớn hoặc build.",
    "Quit what you are not using before starting new work.":
      "Thoát app chưa dùng trước khi mở tác vụ mới.",
    "Emergency controls": "Điều khiển khẩn cấp",
    "Open BlitzClean": "Mở BlitzClean",
    "Using most memory": "Chiếm nhiều RAM nhất",

    // MARK: Settings & Permissions
    "Finish setup": "Hoàn tất thiết lập",
    "%d of 3 allowed": "Đã cấp %d/3 quyền",
    "Notifications": "Thông báo",
    "Accessibility": "Trợ năng",
    "Full Disk Access": "Truy cập toàn ổ đĩa",
    "Warn you before memory or disk runs out.": "Cảnh báo trước khi cạn RAM hoặc đầy ổ đĩa.",
    "Detect frozen app windows on Revive apps.": "Phát hiện cửa sổ bị treo ở mục Khôi phục app.",
    "Measure protected folders such as Mail, Safari and other users' data.":
      "Đo dung lượng thư mục bảo vệ như Mail, Safari và dữ liệu người dùng khác.",
    "Not needed": "Bỏ qua",
    "Hide this request and its badge. You can ask again later.":
      "Ẩn yêu cầu này và huy hiệu. Bạn có thể bật hỏi lại sau.",
    "Allow…": "Cấp quyền…",
    "Not needed: %@.": "Đã bỏ qua: %@.",
    "Ask again": "Hỏi lại",
    "Language": "Ngôn ngữ",
    "Auto (System)": "Tự động",
    "Detected system language: %@. Changes apply immediately.":
      "Ngôn ngữ hệ thống phát hiện được: %@. Áp dụng ngay không cần mở lại app.",
    "Show in menu bar": "Hiển thị trên thanh menu",
    "Memory value": "Kiểu hiển thị RAM",
    "Available GB": "GB trống",
    "Used GB": "GB đang dùng",
    "Used %": "% đang dùng",
    "Available memory includes memory macOS can reclaim for apps.":
      "RAM khả dụng gồm cả phần macOS có thể thu hồi ngay cho ứng dụng.",
    "Disk free": "Dung lượng trống",
    "Status colors": "Màu trạng thái",
    "Keep at least one value in the menu bar.": "Cần giữ ít nhất một thông số trên thanh menu.",
    "Closing the window or pressing ⌘Q keeps monitoring. To exit, choose Stop monitoring and quit from the menu bar’s gear menu.":
      "Đóng cửa sổ hoặc bấm ⌘Q vẫn giữ theo dõi nền. Để thoát hẳn, chọn Dừng theo dõi và thoát ở menu bánh răng trên thanh menu.",
    "Launch at login": "Mở cùng macOS",
    "Memory alerts": "Cảnh báo RAM",
    "Disk alerts · %@ reserve": "Cảnh báo ổ đĩa · mức dự phòng %@",
    "Run builds at background priority": "Chạy build ở mức ưu tiên nền",
    "Typechecks, compilers and agents' scripts use efficiency cores, so apps stay responsive.":
      "Trình biên dịch, typecheck và script của agent dùng nhân tiết kiệm điện để app luôn mượt.",
    "Builds compete with your apps for every core.":
      "Build sẽ tranh chấp toàn bộ nhân CPU với ứng dụng của bạn.",
    "Pause builds before memory runs out": "Tạm dừng build trước khi cạn RAM",
    "Typechecks, bundlers and scripts over 1 GB, agents' included. They resume on their own.":
      "Áp dụng cho typecheck, bundler và script trên 1 GB (kể cả của agent); sẽ tự tiếp tục sau.",
    "Builds run unchecked; a runaway typecheck can restart this Mac.":
      "Build chạy không giới hạn; tác vụ ngốn RAM đột biến có thể làm máy tự khởi động lại.",
    "Alerts paused; monitoring continues": "Đã tắt cảnh báo; vẫn tiếp tục theo dõi",
    "Send test alert": "Gửi cảnh báo thử",
    "Notification settings…": "Cài đặt thông báo…",
    "Project folders": "Thư mục dự án",
    "Home folders are always scanned. Add projects that live elsewhere.":
      "Thư mục Home luôn được quét. Thêm thư mục dự án nếu nằm ở vị trí khác.",
    "Add folder…": "Thêm thư mục…",
    "Remove": "Gỡ",
    "Updates": "Cập nhật",
    "Check for updates automatically": "Tự động kiểm tra cập nhật",
    "Our other apps": "Ứng dụng khác",
    "Source code": "Mã nguồn",
    "BlitzClean %@ by BlitzReels. Open source under MIT. Monitoring and cleanup stay on your Mac; optional AI diagnosis sends your question and a sanitized summary to your chosen provider.":
      "BlitzClean %@ của BlitzReels. Mã nguồn mở MIT. Theo dõi và dọn dẹp chạy hoàn toàn trên máy Mac; tính năng chẩn đoán AI tùy chọn chỉ gửi câu hỏi và bản tóm tắt đã lọc tới nhà cung cấp bạn chọn.",

    // MARK: Overview & Revive Apps
    "Run a full checkup": "Kiểm tra toàn diện",
    "Looks for everything you can remove and everything slowing your Mac. Nothing changes until you choose.":
      "Quét các mục có thể dọn và nguyên nhân làm chậm máy. Không thay đổi gì khi bạn chưa xác nhận.",
    "Measuring your drive to find more space…": "Đang đo ổ đĩa để tìm dung lượng có thể dọn…",
    "Deleting %@": "Đang xóa %@",
    "%d of %d": "%d / %d",
    "Freed %@ so far · %@ free now": "Đã giải phóng %@ · hiện còn trống %@",
    "%@ free now · iOS versions take up to a minute each":
      "Hiện còn trống %@ · mỗi bản iOS có thể mất tới 1 phút",
    "Your Mac is fine": "Máy Mac đang ổn định",
    "Nothing to do. BlitzClean keeps watching and warns you before disk or memory runs out.":
      "Chưa cần xử lý gì. BlitzClean vẫn theo dõi và cảnh báo trước khi cạn ổ đĩa hoặc RAM.",
    "Close %d idle items?": "Đóng %d mục nhàn rỗi?",
    "None of these used the CPU in the last 30 minutes. Apps can still show save dialogs.":
      "Các mục này không dùng CPU trong 30 phút qua. Ứng dụng vẫn có thể hiện hộp thoại lưu bài.",
    "Close %d": "Đóng %d mục",
    "macOS had already closed apps %d times in the hours before.":
      "macOS đã phải tự đóng ứng dụng %d lần trong vài giờ trước đó.",
    "The build brake now pauses builds like these before memory runs out.":
      "Bộ phanh build hiện sẽ tạm dừng các build tương tự trước khi cạn RAM.",
    "Turn on \"Pause builds before memory runs out\" in Settings to stop builds like these first.":
      "Bật \"Tạm dừng build trước khi cạn RAM\" trong Cài đặt để chặn các build như vậy sớm hơn.",
    "These held the most memory: %@.": "Các mục chiếm nhiều RAM nhất: %@.",
    "Got It": "Đã hiểu",
    "Kernel: %@": "Nhân hệ thống: %@",
    "See what uses memory now": "Xem mục đang dùng RAM",
    "%@ is paused and holds %@": "%@ đang tạm dừng và giữ %@",
    "BlitzClean paused it before memory ran out. Memory is still short, so it can't resume. Stop frees its memory; whatever it was building is lost.":
      "BlitzClean đã tạm dừng để tránh cạn RAM. RAM vẫn đang thiếu nên chưa thể tiếp tục. Dừng sẽ giải phóng RAM; tiến trình build dở sẽ mất.",
    "Stop · %@": "Dừng · %@",
    "Resume or stop on Memory": "Tiếp tục hoặc dừng ở mục RAM",
    " and ": " và ",
    "Old downloads of %@ (%@) stay for now: macOS refused to remove them while the disk was nearly full. Delete them on Storage to try again.":
      "Bản tải cũ %@ (%@) tạm giữ lại vì macOS từ chối xóa khi ổ đĩa gần đầy. Bạn có thể thử xóa lại trong mục Dung lượng.",
    "Old iOS simulators (%@) · %@": "iOS Simulator cũ (%@) · %@",
    "%d cache folders · %@": "%d thư mục cache · %@",
    "Trash · %@": "Thùng rác · %@",
    "Review unused node_modules · %@": "Xem node_modules chưa dùng · %@",
    "Review old downloads · %@": "Xem tệp tải về cũ · %@",
    "Your disk is almost full": "Ổ đĩa gần đầy",
    "Your disk is getting full": "Ổ đĩa sắp đầy",
    "Free up disk space": "Giải phóng dung lượng ổ đĩa",
    "%@ left. Nothing can be deleted automatically, so look at what is largest.":
      "Còn trống %@. Không có mục tự xóa an toàn — hãy kiểm tra các thư mục lớn nhất.",
    "See what fills the disk": "Xem mục chiếm ổ đĩa",
    "%@ left. Deleting things apps rebuild by themselves frees up to %@. Your files are not touched.":
      "Còn trống %@. Xóa dữ liệu tạm mà app có thể tự tạo lại sẽ giải phóng tới %@. Tệp cá nhân của bạn không bị đụng tới.",
    "Free up to %@": "Giải phóng tới %@",
    "Deletes: %@": "Sẽ xóa: %@",
    "Memory is full": "RAM đã đầy",
    "Memory is running low": "RAM sắp cạn",
    "Idle apps hold memory": "App nhàn rỗi đang giữ RAM",
    "%@ free and %@ pushed to disk, which slows every app.":
      "Còn trống %@ và đang đẩy %@ swap xuống đĩa, làm chậm toàn bộ ứng dụng.",
    "%@ free.": "Còn trống %@.",
    "Quit %d AI sessions whose terminal closed · %@":
      "Đóng %d phiên AI đã mất terminal · %@",
    "See what uses memory": "Xem mục đang dùng RAM",
    "%d apps and sessions have done nothing for 30 minutes.":
      "%d ứng dụng và phiên không hoạt động suốt 30 phút qua.",
    "Close idle · %@": "Đóng mục rảnh · %@",
    "Closes: %@": "Sẽ đóng: %@",
    "%@ uses the most: %@.": "%@ chiếm nhiều nhất: %@.",
    "%d AI agents are running": "Đang chạy %d phiên AI",
    "Together they hold %@. This Mac has no room for another one. Finish or pause some before starting more.":
      "Tổng cộng đang giữ %@. Máy hiện không đủ RAM để mở thêm phiên mới — hãy hoàn tất hoặc tạm dừng bớt.",
    "See agents": "Xem phiên AI",
    "%@ is maxing out the CPU": "%@ đang đẩy CPU lên tối đa",
    "It has used %@ for over 5 minutes. Pausing frees the CPU now and keeps its work; Resume it later.":
      "Đã dùng %@ liên tục hơn 5 phút. Tạm dừng giúp hạ CPU ngay mà vẫn giữ nguyên trạng thái; có thể tiếp tục sau.",
    "An app is frozen": "Có 1 app bị treo",
    "%d apps are frozen": "Có %d app bị treo",
    "Revive tries to wake them without losing their work.":
      "Khôi phục sẽ thử đánh thức ứng dụng mà không làm mất dữ liệu đang làm.",
    "Revive": "Khôi phục",
    " and %d more": " và %d mục khác",
    "Allow window checks…": "Cấp quyền kiểm tra cửa sổ…",
    "Allow Accessibility to detect frozen windows before macOS flags the app.":
      "Cấp quyền Trợ năng (Accessibility) để phát hiện cửa sổ bị treo sớm hơn.",
    "Check again": "Kiểm tra lại",
    "Revive %d stopped": "Khôi phục %d app đã dừng",

    // MARK: Storage & Cleanup
    "Drive disconnected": "Ổ đĩa đã ngắt kết nối",
    "All drives": "Tất cả ổ đĩa",
    "Home": "Thư mục Home",
    "Largest files": "Tệp lớn nhất",
    "Rank files by size on this drive.": "Xếp hạng tệp theo dung lượng trên ổ đĩa này.",
    "free of %@": "trống / %@",
    "Caches and diagnostic reports": "Cache và báo cáo chẩn đoán",
    "Caches unchanged for 7 days and reports older than 30 days":
      "Cache không đổi sau 7 ngày và báo cáo cũ hơn 30 ngày",
    "Folders that grew back": "Thư mục tăng dung lượng lại",
    "Removal log": "Nhật ký đã dọn",
    "Nothing removed yet": "Chưa dọn mục nào",
    "Simulated devices": "Thiết bị giả lập",
    "Large personal files": "Tệp cá nhân dung lượng lớn",
    "Old downloads and screenshots": "Tệp tải về và ảnh chụp cũ",
    "Dependencies": "Thư viện phụ thuộc",
    "Build caches": "Cache build",
    "npm, Vercel, and Trigger outputs": "Dữ liệu tạm của npm, Vercel và Trigger",
    "Simulator cache": "Cache Simulator",
    "Temporary simulator data": "Dữ liệu tạm của trình giả lập",
    "Worktrees": "Worktree Git",
    "Docker": "Docker",
    "Unused images and build cache": "Image không dùng và build cache",
    "Reclaimable · containers and volumes protected":
      "Có thể thu hồi · container và volume được giữ nguyên",
    "Remove this worktree?": "Gỡ worktree này?",
    "Git checks again that it is merged, then removes the folder. The local branch stays.":
      "Git sẽ kiểm tra lại đã merge trước khi xóa thư mục. Nhánh cục bộ vẫn được giữ nguyên.",
    "Remove worktree": "Gỡ worktree",
    "Remove again": "Xóa lại",
    "Remove %d": "Xóa %d mục",
    "caches": "cache",
    "old files": "tệp cũ",
    "large files": "tệp lớn",
    "project folders": "thư mục dự án",
    "simulators": "simulator",
    "regrown folders": "thư mục phình lại",
    "worktrees": "worktree",
    "Checking %@…": "Đang quét %@…",
    "Some project folders still need measuring": "Một số thư mục dự án vẫn đang cần đo",
    "Project folders checked %@": "Đã quét thư mục dự án %@",
    "Stop worktree scan": "Dừng quét worktree",
    "Rescan all": "Quét lại tất cả",
    "Checking cache folders and reports…": "Đang quét thư mục cache và báo cáo…",
    "No eligible caches or reports found": "Không có cache hay báo cáo nào cần dọn",
    "Back to caches": "Quay lại danh sách cache",
    "Choose items": "Chọn từng mục",
    "Review selection": "Xem mục đã chọn",
    "Review caches": "Xem mục cache",
    "Selected reports are permanently deleted. Apps can rebuild their caches.":
      "Các báo cáo đã chọn sẽ bị xóa vĩnh viễn. Ứng dụng có thể tự tạo lại cache.",
    "Apps can rebuild these caches. Downloads and builds may take longer next time.":
      "Ứng dụng có thể tự tạo lại các cache này. Lần tải hoặc build tới có thể mất thêm chút thời gian.",
    "Delete %@?": "Xóa %@?",
    "Delete 1 item": "Xóa 1 mục",
    "Delete %d items": "Xóa %d mục",
    "Select all": "Chọn tất cả",
    "Kept or skipped · %d": "Đã giữ lại hoặc bỏ qua · %d",
    "Select %@": "Chọn %@",
    "%@ · unchanged for %d+ days": "%@ · không đổi hơn %d ngày",

    // MARK: Memory & CPU
    "By app": "Theo app",
    "Processes": "Tiến trình",
    "Memory is fine": "RAM ổn định",
    "Memory use is rising": "RAM đang tăng",
    "Memory is critically short": "Thiếu RAM nghiêm trọng",
    "macOS is moving memory to disk, which slows every app. Close what you are not using.":
      "macOS đang đẩy RAM xuống đĩa (swap), làm chậm toàn bộ ứng dụng. Hãy đóng bớt app chưa dùng.",
    "%@ is still on disk from earlier. It drains as memory frees up; a restart clears it at once.":
      "Còn %@ swap trên đĩa từ trước. Mức này sẽ giảm dần khi giải phóng RAM; khởi động lại máy sẽ xóa sạch ngay.",
    "%@ of %@ in use · %@ free": "Đang dùng %@ / %@ · còn %@",
    " · %@ moved to disk": " · %@ swap",
    "%@ has been idle %@ and holds %@.": "%@ đã rảnh %@ và đang giữ %@.",
    "%@ uses the most memory: %@.": "%@ đang chiếm nhiều RAM nhất: %@.",
    "None of these used the CPU in the last 30 minutes. Apps are asked to quit, so their save dialogs can still appear.":
      "Các mục này không dùng CPU trong 30 phút qua. Ứng dụng được yêu cầu thoát nhẹ nhàng để hộp thoại lưu dữ liệu vẫn hiện bình thường.",
    "History": "Lịch sử",
    "Apps": "Ứng dụng",
    "Compressed": "Đã nén",
    "Free": "Trống",
    "%@ moved to disk": "%@ swap trên đĩa",
    "Memory macOS moved to disk (swap). Reading it back is slow.":
      "Bộ nhớ macOS đẩy xuống đĩa (swap). Đọc lại từ đĩa sẽ chậm hơn RAM rất nhiều.",
    "Using memory": "Đang dùng RAM",
    "Helpers count toward their app": "Tiến trình phụ được gộp vào ứng dụng chính",
    "Reading what uses memory…": "Đang đo mức dùng RAM…",
    "Nothing to show": "Chưa có dữ liệu",
    "No matches": "Không tìm thấy kết quả",
    "Search processes, apps or PID": "Tìm tiến trình, app hoặc PID",
    "Search apps, AI sessions or projects": "Tìm app, phiên AI hoặc dự án",
    "Pressure in the last 24 hours": "Áp lực RAM trong 24 giờ qua",
    "Memory by process": "RAM theo từng tiến trình",
    "Largest first": "Lớn nhất trước",
    "Your user account · each PID shown once · memory footprint, without child processes.":
      "Tài khoản hiện tại · mỗi PID hiển thị 1 lần · mức RAM riêng, không gồm tiến trình con.",
    "Reading process memory…": "Đang đọc RAM tiến trình…",
    "No matching processes": "Không có tiến trình phù hợp",
    "Unavailable": "Không đọc được",
    "Background process": "Tiến trình nền",
    "Restricted readings show —. Process footprints do not add up to total system RAM.":
      "Mục bị hạn chế quyền hiển thị —. Tổng RAM từng tiến trình không cộng gộp bằng tổng RAM hệ thống.",
    "CPU is maxed out": "CPU chạm trần",
    "CPU is busy": "CPU đang bận",
    "CPU is working": "CPU đang hoạt động",
    "CPU is calm": "CPU ổn định",
    "%@ of %d cores in use": "Đang dùng %@ trên %d nhân",
    " · %@ uses %@": " · %@ dùng %@",
    "Your Mac is hot (%@). macOS slows the CPU until it cools; stopping busy work helps.":
      "Máy đang nóng (%@). macOS sẽ giảm xung CPU tới khi nguội; dừng tác vụ nặng sẽ giúp máy mát nhanh hơn.",
    "%@ has used %@ for %@.": "%@ đã dùng %@ trong %@.",
    "%@ is using %@ right now.": "%@ đang dùng %@.",
    "Using CPU now": "Đang dùng CPU",
    "Open Activity Monitor": "Mở Activity Monitor",
    "Measuring CPU activity…": "Đang đo mức dùng CPU…",
    "Nothing is busy": "CPU đang rảnh",
    "100% equals one core. Pause stops a task and keeps its state; Run in background lets it use only spare CPU.":
      "100% tương ứng 1 nhân CPU. Tạm dừng ngừng tác vụ và giữ nguyên trạng thái; Chạy nền chỉ dùng phần CPU rảnh.",
    "Quit %d detached…": "Đóng %d phiên sót…",
    "Quit %d detached AI agents?": "Đóng %d phiên AI đã tách rời?",
    "Quit detached": "Đóng phiên sót",
    "Agents whose app or terminal already closed":
      "Các phiên AI có ứng dụng hoặc terminal khởi chạy đã đóng",
    "Stop %d idle items?": "Dừng %d mục nhàn rỗi?",
    "Free %@": "Giải phóng %@",

    // MARK: Actions, Badges & Menus
    "Quit": "Thoát",
    "Stop": "Dừng",
    "Pause": "Tạm dừng",
    "Resume": "Tiếp tục",
    "Force Quit…": "Buộc thoát…",
    "Force Quit": "Buộc thoát",
    "Force quit %@?": "Buộc thoát %@?",
    "%@ ends immediately. Unsaved changes are lost.":
      "%@ sẽ đóng ngay lập tức. Thay đổi chưa lưu sẽ mất.",
    "Ends %@ immediately, including unsaved work. Frees %@.":
      "Kết thúc %@ ngay lập tức, kể cả dữ liệu chưa lưu. Giải phóng %@.",
    "1 process": "1 tiến trình",
    "%d processes": "%d tiến trình",
    "Smart Restart": "Khởi động lại an toàn",
    "Restart": "Khởi động lại",
    "Restart %@ cleanly?": "Khởi động lại %@ an toàn?",
    "Quits %@ gracefully and reopens it to reclaim leaked memory. For Google Chrome, automation instances stay untouched and stale locks are cleared.":
      "Đóng %@ nhẹ nhàng rồi mở lại để xả RAM rò rỉ. Với Google Chrome, phiên chạy test/tự động hóa được giữ nguyên và khóa lỗi cũ được dọn sạch.",
    "Pause — keeps memory": "Tạm dừng — giữ RAM",
    "Suspend — keeps memory": "Tạm treo — giữ RAM",
    "Normal priority": "Ưu tiên bình thường",
    "Run in background": "Chạy nền",
    "Show in Finder": "Hiện trong Finder",
    "Show project in Finder": "Mở dự án trong Finder",
    "Copy process IDs": "Sao chép PID",
    "Cancel": "Hủy",
    "Done": "Xong",
    "Save": "Lưu",
    "Show Report": "Xem báo cáo",
    "Turn Off": "Tắt",
    "Exclude": "Loại trừ",
    "Stopping…": "Đang dừng…",
    "Running…": "Đang chạy…",
    "Paused": "Tạm dừng",
    "Detached": "Tách rời",
    "Busy %@": "Bận %@",
    "Idle %@": "Rảnh %@",
    "Background": "Chạy nền",

    // MARK: Background Load
    "Background load": "Tác vụ chạy nền",
    "Runs without anyone starting it": "Tự chạy ngầm khi không mở",
    "Checking what runs in the background…": "Đang kiểm tra tác vụ chạy nền…",
    "Nothing found": "Không phát hiện mục nào",
    "Turn off %@?": "Tắt %@?",
    "Stop Multipass VM %@?": "Dừng máy ảo Multipass %@?",
    "Stop VM": "Dừng VM",
    "Runs multipass stop %@ to shut down the VM cleanly and release its memory. Your VM disk and files stay intact.":
      "Chạy multipass stop %@ để tắt máy ảo an toàn và xả RAM. Ổ đĩa cùng dữ liệu trong VM được giữ nguyên.",
    "It stops now and no longer starts at login. Its file moves to LaunchAgents/%@, so moving it back turns it on again.":
      "Dịch vụ sẽ dừng ngay và không tự mở khi đăng nhập. Tệp plist chuyển vào LaunchAgents/%@ — chuyển lại là bật lại như cũ.",
    "Fails every %@ · %@ · %@": "Lỗi mỗi %@ · %@ · %@",
    "Fails · %@ · %@": "Lỗi · %@ · %@",
    "Starts at login and restarts when it exits · %@":
      "Tự chạy khi đăng nhập và tự khởi động lại khi thoát · %@",
    "Starts at login · %@": "Tự chạy khi đăng nhập · %@",
    "%d copies, one per agent session · load it only in the repos that use it":
      "%d bản sao (mỗi phiên AI một bản) · chỉ nên nạp ở repo thực sự dùng",
    "once": "1 lần",
    "%d times": "%d lần",
    "Wrote %@ in %@ · macOS flagged it %@ this week":
      "Đã ghi %@ trong %@ · macOS cảnh báo %@ tuần này",
    "%ds": "%d giây",
    "%d min": "%d phút",
    "%d h": "%d giờ",
    "command not found (exit 127)": "không tìm thấy lệnh (mã thoát 127)",
    "not executable (exit 126)": "không có quyền thực thi (mã thoát 126)",
    "killed by signal %d": "bị dừng bởi tín hiệu %d",
    "exit %d": "mã thoát %d",
    "Spotlight indexing dev caches": "Spotlight đang lập chỉ mục cache dev",
    "%d workers (%d%% CPU) · exclude %@": "%d tiến trình (%d%% CPU) · nên loại trừ %@",
    "Multipass VM · %@": "Máy ảo Multipass · %@",
    "Virtual machine": "Máy ảo",
    "Holds its memory until stopped · multipass stop %@":
      "Giữ cố định RAM tới khi dừng · multipass stop %@",
    "Holds its memory until stopped · %@": "Giữ cố định RAM tới khi dừng · %@",
    "Purging caches makes macOS read files again and does not free the memory builds hold":
      "Xóa bộ đệm chỉ làm macOS phải đọc lại tệp từ đĩa và không giải phóng RAM do build giữ",
    "Turned off %@. To turn it on again, move it back from LaunchAgents/%@.":
      "Đã tắt %@. Để bật lại, chuyển tệp từ LaunchAgents/%@ về chỗ cũ.",
    "launchctl list timed out": "launchctl list quá thời gian chờ",
    "launchctl list exited %d": "launchctl list trả về mã lỗi %d",
    "launchctl list output was malformed": "kết quả launchctl list không hợp lệ",
    "Disabled %@ for future logins (moved to LaunchAgents/%@), but could not verify whether the running instance stopped (%@).":
      "Đã tắt tự chạy cho %@ ở các lần đăng nhập sau (chuyển vào LaunchAgents/%@), nhưng chưa xác minh được tiến trình hiện tại đã dừng (%@).",
    "Disabled %@ for future logins (moved to LaunchAgents/%@), but stopping the running instance failed (%@).":
      "Đã tắt tự chạy cho %@ ở các lần đăng nhập sau (chuyển vào LaunchAgents/%@), nhưng dừng tiến trình đang chạy thất bại (%@).",
    "Stopped %@, but couldn't move its file: %@":
      "Đã dừng %@, nhưng không chuyển được tệp plist: %@",
    "Could not stop or disable %@: %@": "Không thể dừng hoặc tắt %@: %@",
    "Invalid VM name: %@.": "Tên máy ảo không hợp lệ: %@.",
    "Multipass CLI not found. Stop %@ from Multipass directly.":
      "Không tìm thấy Multipass CLI. Hãy dừng %@ trực tiếp trong Multipass.",
    "Stopped Multipass VM %@.": "Đã dừng máy ảo Multipass %@.",
    "Could not stop Multipass VM %@ (exit %d).": "Không thể dừng máy ảo Multipass %@ (mã %d).",
    "Could not stop %@: %@": "Không thể dừng %@: %@",
    "No eligible cache directories were updated.":
      "Không có thư mục cache hợp lệ nào được cập nhật.",
    "Excluded from Spotlight: %@.": "Đã loại trừ khỏi Spotlight: %@.",
    "Quit %@.": "Đã thoát %@.",
    "%@ didn't quit. Quit it from its menu.":
      "%@ chưa thoát. Hãy thoát trực tiếp từ menu của ứng dụng.",

    // MARK: AI Advisor
    "On-demand AI Diagnosis": "Chẩn đoán AI theo yêu cầu",
    "Runs only when you click Diagnose. Sends a sanitized summary (no env vars or secrets) and never executes actions without your confirmation.":
      "Chỉ chạy khi bạn bấm Chẩn đoán. Chỉ gửi tóm tắt đã lọc (không gửi biến môi trường hay mật khẩu) và luôn hỏi xác nhận trước khi thực thi.",
    "Hide Provider": "Ẩn cấu hình",
    "AI Provider": "Nguồn AI",
    "Provider": "Nguồn AI",
    "Local CLI": "CLI cục bộ",
    "OpenAI API": "OpenAI API",
    "Anthropic": "Anthropic",
    "Gemini API": "Gemini API",
    "Installed CLI": "CLI đã cài",
    "Ready": "Sẵn sàng",
    "Not found": "Chưa cài",
    "Uses your already-authenticated CLI in an isolated read-only mode (no separate API key). The CLI still sends the sanitized snapshot to its remote AI provider.":
      "Dùng CLI đã đăng nhập sẵn ở chế độ cô lập, tắt toàn bộ công cụ (không cần API key rời). Lưu ý: CLI vẫn gửi bản tóm tắt đã lọc lên máy chủ AI của tài khoản CLI.",
    "Base URL": "Base URL",
    "Model": "Model",
    "API Key": "API Key",
    "Stored securely in macOS Keychain": "Lưu bảo mật trong macOS Keychain",
    "Ask why your Mac is slow, or what is safe to stop…":
      "Hỏi nguyên nhân máy chậm hoặc tiến trình nào tắt an toàn…",
    "Diagnose": "Chẩn đoán",
    "Diagnosing…": "Đang phân tích…",
    "Why is my Mac slow?": "Sao máy bị chậm?",
    "Safe RAM cleanup": "Dọn RAM an toàn",
    "Audit VMs & background": "Kiểm tra VM & chạy nền",
    "Why is my Mac slow right now? Rank the safest fixes first.":
      "Tại sao máy Mac của tôi đang chậm? Xếp hạng các cách xử lý an toàn nhất trước.",
    "Give me a safe RAM & swap cleanup plan without interrupting active work.":
      "Đề xuất kế hoạch giải phóng RAM & swap an toàn mà không làm gián đoạn việc đang chạy.",
    "Audit background services, VMs, and idle dev tools I can turn off.":
      "Kiểm tra các dịch vụ chạy nền, máy ảo VM và công cụ dev đang rảnh có thể tắt.",
    "Inspect Snapshot": "Xem dữ liệu gửi",
    "Hide Snapshot": "Ẩn dữ liệu gửi",
    "Collecting live vitals and analyzing with %@…":
      "Đang thu thập thông số máy và phân tích bằng %@…",
    "Diagnosis": "Kết quả chẩn đoán",
    "Proposed actions (requires confirmation)": "Hành động đề xuất (cần xác nhận)",
    "All actions route through BlitzClean safety checks":
      "Mọi hành động đều qua lớp kiểm tra an toàn của BlitzClean",
    "Sanitized Snapshot Sent to AI": "Bản tóm tắt đã lọc gửi cho AI",
    "Runs through BlitzClean's identity-verified executor.":
      "Thực thi qua trình xử lý có xác minh danh tính tiến trình của BlitzClean.",
    "SAFE": "AN TOÀN",
    "CAUTION": "CẨN TRỌNG",
    "CRITICAL": "RỦI RO CAO",
    "Quit App": "Thoát app",
    "Stop Process": "Dừng tiến trình",
    "Stop Session": "Dừng phiên AI",
    "Shutdown Simulators": "Tắt Simulator",
    "Exclude Caches": "Loại trừ cache",
    "Turn Off Agent": "Tắt dịch vụ nền",
    "Shut down booted iOS Simulators": "Tắt các iOS Simulator đang bật",
    "Exclude dev caches from Spotlight": "Chặn Spotlight lập chỉ mục cache dev",
    "Stop %@": "Dừng %@",
    "Stop %@ (PID %d)": "Dừng %@ (PID %d)",
    "Quit %@": "Thoát %@",
    "Smart Restart %@": "Khởi động lại an toàn %@",
    "Stop AI session: %@": "Dừng phiên AI: %@",
    "Stop Multipass VM: %@": "Dừng máy ảo Multipass: %@",
    "Turn off LaunchAgent: %@": "Tắt LaunchAgent: %@",
    "Devices: %@.": "Thiết bị: %@.",
    "Wait for running actions to finish before starting a new diagnosis.":
      "Chờ hành động đang chạy hoàn tất trước khi chẩn đoán mới.",
    "A new diagnosis is running. Wait for it to finish before executing actions.":
      "Đang chạy phiên chẩn đoán mới. Chờ hoàn tất trước khi thực thi hành động.",
    "This proposal is from an older diagnosis. Review the latest diagnosis first.":
      "Đề xuất này thuộc phiên chẩn đoán cũ. Hãy xem kết quả chẩn đoán mới nhất trước.",
    "Enter an API key for %@ before running diagnosis.":
      "Vui lòng nhập API key cho %@ trước khi chẩn đoán.",
    "%@ CLI was not found in /opt/homebrew/bin, /usr/local/bin, or ~/.local/bin.":
      "Không tìm thấy %@ CLI tại /opt/homebrew/bin, /usr/local/bin hoặc ~/.local/bin.",
    "Installed CLI does not support required isolation flags: %@":
      "Phiên bản CLI đã cài không hỗ trợ các cờ cô lập bắt buộc: %@",
    "Invalid API URL: %@": "URL API không hợp lệ: %@",
    "API returned HTTP %d: %@": "API trả về mã HTTP %d: %@",
    "%@ timed out after 90 seconds.": "%@ quá thời gian chờ sau 90 giây.",
    "CLI exited with status %d: %@": "CLI kết thúc với mã lỗi %d: %@",
    "The AI provider returned an empty response.": "Nhà cung cấp AI trả về phản hồi trống.",
    "%@ is already closing.": "%@ đang trong quá trình đóng.",
    "%@ stayed open (check for unsaved changes).":
      "%@ vẫn đang mở (hãy kiểm tra dữ liệu chưa lưu).",
    "%@ is not eligible to quit or is no longer running.":
      "%@ không thể thoát hoặc đã dừng chạy.",
    "%@ is not eligible to restart or is no longer running.":
      "%@ không thể khởi động lại hoặc đã dừng chạy.",
    "%@ (PID %d) is still running.": "%@ (PID %d) vẫn đang chạy.",
    "Stopped %@ (PID %d).": "Đã dừng %@ (PID %d).",
    "Leftover process %@ changed identity or is no longer in the live leftover list.":
      "Tiến trình sót %@ đã thay đổi danh tính hoặc không còn trong danh sách hiện tại.",
    "AI session %@ did not finish stopping.": "Phiên AI %@ chưa dừng hoàn toàn.",
    "Stopped AI session %@.": "Đã dừng phiên AI %@.",
    "AI session %@ is no longer running.": "Phiên AI %@ không còn chạy.",
    "No booted iOS Simulators were recorded.": "Không ghi nhận iOS Simulator nào đang bật.",
    "Shut down %@.": "Đã tắt %@.",
    "LaunchAgent %@ was not found in the current background scan.":
      "Không tìm thấy LaunchAgent %@ trong lần quét nền hiện tại.",

    // MARK: Smart Restart & Measured Results
    "Free disk space": "Dung lượng trống",
    "Free memory": "RAM trống",
    "%@ is still %@; other apps may be using what was freed.":
      "%@ hiện vẫn là %@; các ứng dụng khác có thể đang dùng phần vừa giải phóng.",
    "%@ went from %@ to %@.": "%@ tăng từ %@ lên %@.",
    "Closed %d of %d.": "Đã đóng %d / %d mục.",
    "No default-profile Google Chrome process was found (automation/custom profiles untouched).":
      "Không tìm thấy tiến trình Google Chrome hồ sơ mặc định (các phiên tự động hóa/hồ sơ riêng được giữ nguyên).",
    "Multiple Google Chrome instances (%d) are running; restart Chrome manually.":
      "Đang có %d phiên Google Chrome cùng chạy; vui lòng tự khởi động lại Chrome.",
    "Google Chrome process identity changed before restart. Try again.":
      "Danh tính tiến trình Google Chrome đã thay đổi trước khi khởi động lại. Vui lòng thử lại.",
    "Google Chrome did not finish quitting within 10s (check for open save dialogs).":
      "Google Chrome chưa thoát xong sau 10 giây (hãy kiểm tra hộp thoại lưu đang mở).",
    "Closed Google Chrome, but could not remove stale lock(s): %@.":
      "Đã đóng Google Chrome, nhưng không thể xóa khóa cũ: %@.",
    "Closed Google Chrome, but could not relaunch it. Open it from Applications.":
      "Đã đóng Google Chrome, nhưng không thể mở lại tự động. Hãy mở lại từ Applications.",
    "Restarted Google Chrome safely (automation instances untouched).":
      "Đã khởi động lại Google Chrome an toàn (các phiên tự động hóa được giữ nguyên).",
    "%@ process identity changed before restart. Refresh and try again.":
      "Danh tính tiến trình %@ đã thay đổi trước khi khởi động lại. Hãy làm mới và thử lại.",
    "Could not ask %@ to quit.": "Không thể gửi yêu cầu thoát tới %@.",
    "%@ did not finish quitting within 10s (it may have unsaved work).":
      "%@ chưa thoát xong sau 10 giây (có thể đang còn dữ liệu chưa lưu).",
    "Closed %@, but could not relaunch it. Open it from Applications.":
      "Đã đóng %@, nhưng không thể mở lại tự động. Hãy mở lại từ Applications.",
    "Restarted %@.": "Đã khởi động lại %@.",

    // MARK: Shared Controls, Build Brake, Leaders & Overview Audit
    "Show fewer": "Thu gọn",
    "Show all %@ %@": "Xem tất cả %@ %@",
    "items": "mục",
    "findings": "mục",
    "Clear search": "Xóa tìm kiếm",
    "Paused to protect memory": "Tạm dừng để bảo vệ RAM",
    "Paused builds keep their memory": "Build đang tạm dừng vẫn giữ phần RAM đã cấp",
    "Paused %d min · memory is still short, so it can't resume. Stop frees its memory.":
      "Đã tạm dừng %d phút · RAM vẫn đang thiếu nên chưa thể tiếp tục. Dừng sẽ giải phóng RAM.",
    "Paused %d min · resumes on its own when memory recovers":
      "Đã tạm dừng %d phút · sẽ tự chạy tiếp khi RAM ổn định lại",
    "More actions for %@": "Thêm thao tác cho %@",
    "Biggest CPU spikes": "Đỉnh dùng CPU cao nhất",
    "Biggest memory users": "Dùng RAM nhiều nhất",
    "Recording which apps use the most CPU…": "Đang ghi nhận app dùng nhiều CPU nhất…",
    "Recording which apps use the most memory…": "Đang ghi nhận app dùng nhiều RAM nhất…",
    "Helpers count toward their app. 100% equals one core. Pick a range above to look further back.":
      "Tiến trình phụ gộp vào ứng dụng chính. 100% bằng 1 nhân CPU. Chọn mốc thời gian phía trên để xem xa hơn.",
    "Helpers count toward their app. Pick a range above to look further back.":
      "Tiến trình phụ gộp vào ứng dụng chính. Chọn mốc thời gian phía trên để xem xa hơn.",
    "peak": "đỉnh",
    " · Mac at %@": " · Máy ở mức %@",
    "Top user for %@ · peak %@": "Dẫn đầu trong %@ · đỉnh lúc %@",
    "Cleaning eligible caches": "Đang dọn các cache hợp lệ",
    "Checking your Mac": "Đang kiểm tra máy Mac",
    "Ready for a checkup": "Sẵn sàng kiểm tra",
    "1 thing worth doing": "1 mục nên xử lý",
    "%d things worth doing": "%d mục nên xử lý",
    "Some caches were kept": "Một số cache đã được giữ lại",
    "Nothing worth cleaning right now": "Hiện chưa có mục nào cần dọn",
    "No actions in the checked locations": "Không có mục cần xử lý ở các vị trí đã quét",
    "%d of %d caches checked before removal": "Đã kiểm tra %d / %d cache trước khi xóa",
    "Findings appear as each check finishes.": "Kết quả sẽ hiện dần khi từng mục quét xong.",
    "Finds what you can remove and what is slowing your Mac. Nothing changes until you choose.":
      "Tìm các mục có thể xóa và nguyên nhân làm chậm máy. Không thay đổi gì khi bạn chưa chọn.",
    "Some items were kept or could not be fully checked.":
      "Một số mục đã được giữ lại hoặc chưa thể kiểm tra đầy đủ.",
    "Checked rebuildable storage and current app activity.":
      "Đã kiểm tra bộ nhớ tạm có thể tái tạo và hoạt động ứng dụng hiện tại.",
    "Nothing is removed until you choose.": "Không có gì bị xóa khi bạn chưa xác nhận.",
    "Check my Mac": "Kiểm tra máy",
    "Audit only. Nothing is removed or stopped by this check.":
      "Chỉ kiểm tra — không xóa tệp hay dừng ứng dụng nào.",
    "Hide details": "Ẩn chi tiết",
    "Check details": "Chi tiết kiểm tra",
    "caches checked": "cache đã kiểm tra",
    "checks finished": "mục kiểm tra hoàn tất",
    "Checked at %@. %@": "Đã kiểm tra lúc %@. %@",
    "Up to %@ to reclaim": "Có thể giải phóng tới %@",
    "%d of %d %@": "%d / %d %@",
    "Next moves": "Bước tiếp theo",
    "Ready actions are available now": "Các hành động sẵn sàng đã có thể thực hiện",
    "Estimates · nothing changes until you choose":
      "Ước tính · không thay đổi gì khi bạn chưa xác nhận",
    "%@ removed": "Đã xóa %@",
    "From eligible caches": "Từ các cache hợp lệ",
    "No caches were removed": "Chưa có cache nào bị xóa",
    "Disk space increased by %@. Other disk activity affects this reading.":
      "Dung lượng trống tăng thêm %@. Hoạt động ghi đĩa khác có thể ảnh hưởng tới số đo này.",
    "No increase in available disk space was measured. Other activity affects this reading.":
      "Chưa ghi nhận dung lượng trống tăng thêm. Hoạt động ghi đĩa khác có thể ảnh hưởng tới số đo này.",
    "%d kept after rechecking; see the reasons below.":
      "Đã giữ lại %d mục sau khi kiểm tra lại; xem lý do bên dưới.",
    "Hide skipped items": "Ẩn mục bỏ qua",
    "Why items were kept": "Lý do giữ lại",
    "Disk-space change could not be measured.": "Không thể đo mức thay đổi dung lượng trống.",
    "%@ · Disk space checked again after cleanup":
      "%@ · Đã kiểm tra lại dung lượng đĩa sau khi dọn",

    // MARK: Revive Apps Details
    "Stopped or frozen": "Đang dừng hoặc bị treo",
    "Running": "Đang chạy",
    "No running apps to check": "Không có ứng dụng nào đang chạy để kiểm tra",
    "No matching apps": "Không có ứng dụng phù hợp",
    "Quit or crashed": "Đã thoát hoặc gặp sự cố",
    "Search apps": "Tìm ứng dụng",
    "Unsaved changes in %@ will be lost.": "Thay đổi chưa lưu trong %@ sẽ bị mất.",
    "Checking %d of %d apps…": "Đang kiểm tra %d / %d ứng dụng…",
    "Unsaved changes will be lost.": "Thay đổi chưa lưu sẽ bị mất.",
    "This app is protected from Force Quit.": "Ứng dụng này được bảo vệ khỏi Buộc thoát.",
    "Force Quit %@": "Buộc thoát %@",
    "Crashed": "Bị văng",
    "Reopen": "Mở lại",
    "Dismiss": "Bỏ qua",
    "Revived": "Đã khôi phục",
    "Responding": "Đang phản hồi",
    "Window unchecked": "Chưa kiểm tra cửa sổ",
    "Not responding": "Không phản hồi",
    "Still stopped": "Vẫn đang dừng",
    "Couldn't revive": "Không khôi phục được",
    "Stopped": "Đã dừng",
    "Unknown": "Không rõ",
    "Not checked": "Chưa kiểm tra",
    "Reviving and watching the app": "Đang khôi phục và theo dõi ứng dụng",
    "Checking whether the window responds": "Đang kiểm tra cửa sổ có phản hồi không",
    "The process is running. Allow Accessibility to detect frozen windows.":
      "Tiến trình đang chạy. Cấp quyền Trợ năng (Accessibility) để phát hiện cửa sổ bị treo.",
    "Reviving…": "Đang khôi phục…",
    "Checking…": "Đang kiểm tra…",

    // MARK: Connected Drives, Drive Breakdown & Folder Explorer
    "Connected drives": "Ổ đĩa đã kết nối",
    "Expanded": "Đang mở rộng",
    "Collapsed": "Đang thu gọn",
    "%@ total": "Tổng %@",
    "Capacity unavailable": "Không đọc được dung lượng",
    "%@ used, %@ free": "Đã dùng %@, còn %@",
    "Used": "Đã dùng",
    "used": "đã dùng",
    "Analyze %@": "Phân tích %@",
    "See what uses space on %@": "Xem mục đang chiếm dung lượng trên %@",
    "%@ used · %@ free": "Đã dùng %@ · còn %@",
    "Browse folders": "Duyệt thư mục",
    "No mounted drives found": "Không tìm thấy ổ đĩa nào",
    "Hide other volumes": "Ẩn phân vùng khác",
    "Show other volumes · %d": "Hiện phân vùng khác · %d",
    "%@ on %@": "%@ trên %@",
    "Deleting…": "Đang xóa…",
    "· %@ more macOS can free on its own": "· thêm %@ macOS có thể tự giải phóng",
    "Purgeable space: iCloud copies, snapshots and caches macOS removes when needed.":
      "Dung lượng có thể dọn tự động: bản sao iCloud, snapshot và cache macOS tự xóa khi cần.",
    "Scan again": "Quét lại",
    "Show what is in %@": "Xem chi tiết trong %@",
    "Measuring the whole drive · %@ files checked":
      "Đang đo toàn bộ ổ đĩa · đã quét %@ tệp",
    "Measured %@": "Đã đo %@",
    "Measuring the whole drive…": "Đang đo toàn bộ ổ đĩa…",
    "Delete all": "Xóa tất cả",
    "Open to see the files inside and delete them":
      "Mở để xem các tệp bên trong và chọn xóa",
    "Some folders need Full Disk Access to be measured.":
      "Một số thư mục cần quyền Truy cập toàn ổ đĩa để đo dung lượng.",
    "Actions for %@": "Thao tác cho %@",
    "Browse folder": "Duyệt thư mục",
    "%@ folders · %@": "%@ thư mục · %@",
    "Delete": "Xóa",
    "Empty Trash": "Dọn Thùng rác",
    "Delete devices": "Xóa thiết bị",
    "Move to Trash": "Chuyển vào Thùng rác",
    "Review": "Xem lại",
    "Your files": "Tệp của bạn",
    "Projects and other folders": "Dự án và thư mục khác",
    "Caches and temporary files": "Cache và tệp tạm",
    "iOS simulators": "iOS Simulator",
    "AI tools": "Công cụ AI",
    "Docker and virtual machines": "Docker và máy ảo",
    "Messages and mail": "Tin nhắn và thư",
    "App data": "Dữ liệu ứng dụng",
    "Trash": "Thùng rác",
    "macOS and system": "macOS và hệ thống",
    "Documents, downloads, photos and media · browse to choose what goes":
      "Tài liệu, tệp tải về, ảnh và media · duyệt để tự chọn mục cần xóa",
    "Code and other folders in your home folder":
      "Mã nguồn và các thư mục khác trong thư mục Home",
    "Rebuilt automatically · safe to delete": "Tự tạo lại được · xóa an toàn",
    "Simulated iPhones and iOS versions installed by Xcode":
      "iPhone giả lập và các phiên bản iOS do Xcode cài đặt",
    "Codex and Claude chats, worktrees and temporary files":
      "Dữ liệu Codex, Claude, worktree và tệp tạm",
    "Container images, volumes and Linux VM disks":
      "Image container, volume và ổ đĩa máy ảo Linux",
    "Installed applications": "Ứng dụng đã cài đặt",
    "Attachments and mailboxes · remove them in the app":
      "Tệp đính kèm và hộp thư · nên xóa trực tiếp trong ứng dụng",
    "Settings, databases and downloads kept by apps":
      "Cấu hình, cơ sở dữ liệu và tệp tải về của ứng dụng",
    "Deleted items still using space": "Các mục đã xóa nhưng vẫn chiếm dung lượng",
    "Managed by macOS": "Do macOS quản lý",
    "Delete %d caches?": "Xóa %d mục cache?",
    "Up to %@ is permanently deleted. Apps and tools rebuild these when needed. Items an app has open or used recently are kept.":
      "Tối đa %@ sẽ bị xóa vĩnh viễn. Ứng dụng và công cụ sẽ tự tạo lại khi cần. Các mục đang mở hoặc mới dùng gần đây được giữ lại.",
    "Delete %d items?": "Xóa %d mục?",
    "Up to %@ is permanently deleted. Versions Xcode no longer lists need free space about their own size to be removed.":
      "Tối đa %@ sẽ bị xóa vĩnh viễn. Các phiên bản Xcode không còn liệt kê cần dung lượng trống tương đương để gỡ bỏ.",
    "Delete %@": "Xóa %@",
    "Empty the Trash?": "Dọn sạch Thùng rác?",
    "%@ is permanently deleted. This cannot be undone.":
      "%@ sẽ bị xóa vĩnh viễn và không thể hoàn tác.",
    "Delete simulator devices?": "Xóa các thiết bị giả lập?",
    "Every simulated device is deleted with the apps and data installed on it (up to %@). Running simulators are shut down first. Xcode creates new devices when you need them, and iOS versions stay installed.":
      "Toàn bộ thiết bị giả lập cùng ứng dụng và dữ liệu bên trong (tối đa %@) sẽ bị xóa. Simulator đang chạy sẽ tắt trước. Xcode có thể tạo thiết bị mới khi cần, các bản iOS vẫn được giữ lại.",
    "%@ is permanently deleted, with the simulated devices that use this version. Running ones are shut down first. Xcode downloads it again if you need it. Versions Xcode no longer lists need free space about their own size to be removed.":
      "%@ cùng các thiết bị giả lập dùng phiên bản này sẽ bị xóa vĩnh viễn. Simulator đang chạy sẽ tắt trước. Xcode có thể tải lại khi cần. Các bản Xcode không còn liệt kê cần dung lượng trống tương đương để gỡ.",
    "Move %@ to Trash?": "Chuyển %@ vào Thùng rác?",
    "The app goes to the Trash; empty it to free %@. Its settings stay in App data.":
      "Ứng dụng sẽ được chuyển vào Thùng rác; dọn Thùng rác để giải phóng %@. Cấu hình vẫn giữ trong Dữ liệu ứng dụng.",
    "Delete leftover app data?": "Xóa dữ liệu sót của ứng dụng?",
    "The app that created this is no longer installed. %@ is permanently deleted.":
      "Ứng dụng tạo dữ liệu này đã bị gỡ cài đặt. %@ sẽ bị xóa vĩnh viễn.",
    " or used in the last day": " hoặc mới dùng trong 24 giờ qua",
    " or used in the last 6 hours": " hoặc mới dùng trong 6 giờ qua",
    " or used in the last hour": " hoặc mới dùng trong 1 giờ qua",
    "Up to %@ is permanently deleted. %@. Items an app has open%@ are kept.":
      "Tối đa %@ sẽ bị xóa vĩnh viễn. %@. Các mục đang mở%@ sẽ được giữ lại.",
    "Reading folder…": "Đang đọc thư mục…",
    "No readable items in this folder": "Không có mục nào đọc được trong thư mục này",
    "This folder is empty": "Thư mục này trống",
    "No matching items": "Không có mục phù hợp",
    "Show more · %@ items": "Xem thêm · %@ mục",
    "%@ item": "%@ mục",
    "%@ items": "%@ mục",
    "%d selected": "Đã chọn %d",
    "Move to Trash…": "Chuyển vào Thùng rác…",
    "Delete permanently…": "Xóa vĩnh viễn…",
    "this item": "mục này",
    "%d items": "%d mục",
    "Some items belong to an app such as Codex, Claude or Docker; it can lose history or settings.":
      "Một số mục thuộc ứng dụng như Codex, Claude hoặc Docker; xóa có thể làm mất lịch sử hoặc cấu hình.",
    "Permanently delete %@?": "Xóa vĩnh viễn %@?",
    "%@ is deleted now, including everything inside folders. This cannot be undone.":
      "%@ sẽ bị xóa ngay lập tức, bao gồm toàn bộ tệp bên trong thư mục. Không thể hoàn tác.",
    "Folders include all their contents. Restore from Trash if needed; empty it to reclaim space.":
      "Thư mục gồm toàn bộ nội dung bên trong. Có thể khôi phục từ Thùng rác nếu cần; dọn Thùng rác để thu hồi dung lượng.",
    "Back": "Quay lại",
    "Return to the previous folder in BlitzClean": "Quay về thư mục trước trong BlitzClean",
    "Forward": "Tiến tới",
    "Return to the next folder in BlitzClean": "Đi tới thư mục tiếp theo trong BlitzClean",
    "Open %@ in BlitzClean": "Mở %@ trong BlitzClean",
    "Refresh": "Làm mới",
    "Stop measuring": "Dừng đo",
    "Refresh folder": "Làm mới thư mục",
    "Stop measuring folder sizes": "Dừng đo dung lượng thư mục",
    "Search this folder": "Tìm trong thư mục này",
    "Hidden files": "Tệp ẩn",
    "Delete simulated devices with Apple’s tools.":
      "Xóa thiết bị giả lập bằng công cụ chính thức của Apple.",
    "Manage devices": "Quản lý thiết bị",
    "Measuring sizes · %@ files checked": "Đang đo dung lượng · đã quét %@ tệp",
    "Sizes from %@": "Số liệu lúc %@",
    "Select all visible items": "Chọn tất cả mục đang hiển thị",
    "Name": "Tên",
    "Name ↑": "Tên ↑",
    "Size on disk ↓": "Dung lượng đĩa ↓",
    "Size on disk": "Dung lượng đĩa",
    "Measuring…": "Đang đo…",
    "Unreadable": "Không đọc được",
    "Open folder": "Mở thư mục",
    "Review cleanup": "Xem mục dọn dẹp",
    "login service": "dịch vụ đăng nhập",

    // MARK: Updates & Process Signals
    "Restart to update to %@": "Khởi động lại để lên %@",
    "Update to %@": "Cập nhật lên %@",
    "Show download": "Xem tải xuống",
    "View releases": "Xem bản phát hành",
    "Check for updates": "Kiểm tra cập nhật",
    "Checks when BlitzClean opens and once a day.":
      "Tự kiểm tra khi mở BlitzClean và mỗi ngày một lần.",
    "Automatic checks are off.": "Đã tắt tự động kiểm tra cập nhật.",
    "Looking for a newer version…": "Đang tìm phiên bản mới hơn…",
    "BlitzClean %@ is the latest version.": "BlitzClean %@ là phiên bản mới nhất.",
    "BlitzClean %@ is available.": "Đã có BlitzClean %@.",
    "Downloading BlitzClean %@…": "Đang tải BlitzClean %@…",
    "BlitzClean %@ is ready to install.": "BlitzClean %@ đã sẵn sàng cài đặt.",
    "BlitzClean %@ is downloaded. Restarting takes a few seconds.":
      "Đã tải xong BlitzClean %@. Khởi động lại chỉ mất vài giây.",
    "This build has no update feed. Download releases from GitHub.":
      "Bản dựng cục bộ này không dùng nguồn cập nhật tự động. Bạn có thể tải bản phát hành trên GitHub.",
    "%@ already exited or changed. The list is refreshed.":
      "%@ đã thoát hoặc thay đổi. Danh sách đã được làm mới.",
    "%@ is still running. Use Force Quit to end it now.":
      "%@ vẫn đang chạy. Dùng Buộc thoát để dừng ngay.",
    "%@ has processes that did not respond yet.":
      "%@ có tiến trình chưa phản hồi.",
    "%@ paused · CPU stopped, %@ still held.":
      "Đã tạm dừng %@ · CPU đã ngừng, vẫn đang giữ %@ RAM.",
    "%@ resumed.": "Đã cho %@ chạy tiếp.",
    "%@ stopped.": "Đã dừng %@.",

    // MARK: Dashboard Audit Recommendations
    "Memory & CPU": "RAM & CPU",
    "Caches": "Cache",
    "Personal files": "Tệp cá nhân",
    "Project data": "Dữ liệu dự án",
    "App responsiveness": "Phản hồi ứng dụng",
    "Checked": "Đã kiểm tra",
    "Partly checked": "Kiểm tra một phần",
    "Review storage": "Xem dung lượng",
    "Review CPU": "Xem CPU",
    "Review memory": "Xem RAM",
    "1 detached AI session": "1 phiên AI đã tách rời",
    "%d detached AI sessions": "%d phiên AI đã tách rời",
    "Using %@ RAM. Review before quitting; work may still be running.":
      "Đang dùng %@ RAM. Kiểm tra trước khi đóng vì tác vụ có thể vẫn đang chạy.",
    "Review sessions": "Xem phiên AI",
    "1 app is stopped or frozen": "1 ứng dụng đang dừng hoặc bị treo",
    "%d apps are stopped or frozen": "%d ứng dụng đang dừng hoặc bị treo",
    "Review each app to resume it or check its response.":
      "Kiểm tra từng ứng dụng để khôi phục hoặc xem phản hồi.",
    "Review apps": "Xem ứng dụng",
    "%@ of old caches": "%@ cache cũ",
    "Permanently removes eligible caches. Apps rebuild them when needed.":
      "Xóa vĩnh viễn các cache hợp lệ. Ứng dụng sẽ tự tạo lại khi cần.",
    "Clean %@": "Dọn %@",
    "%@ of old diagnostic reports": "%@ báo cáo chẩn đoán cũ",
    "Review reports older than 30 days before removing them.":
      "Xem lại các báo cáo cũ hơn 30 ngày trước khi xóa.",
    "Review reports": "Xem báo cáo",
    "%@ in large personal files": "%@ tệp cá nhân dung lượng lớn",
    "%@ videos, images, archives and folders. Pick what goes to the Trash.":
      "%@ video, ảnh, tệp nén và thư mục. Tự chọn mục cần chuyển vào Thùng rác.",
    "Review files": "Xem tệp",
    "%@ of old downloads and screenshots": "%@ tệp tải về và ảnh chụp cũ",
    "1 item unused for %@. They go to the Trash, with Undo.":
      "1 mục không dùng trong %@. Chuyển vào Thùng rác, có thể Hoàn tác.",
    "%@ items unused for %@. They go to the Trash, with Undo.":
      "%@ mục không dùng trong %@. Chuyển vào Thùng rác, có thể Hoàn tác.",
    "Review old files": "Xem tệp cũ",
    "%@ reclaimable in Docker": "%@ có thể thu hồi từ Docker",
    "Unused images and build cache. Containers and volumes stay protected.":
      "Image không dùng và build cache. Container và volume vẫn được giữ nguyên.",
    "Review Docker": "Xem Docker",
    "%@ of rebuildable project data": "%@ dữ liệu dự án có thể tái tạo",
    "Dependencies and folders that grew back. Choose what to remove.":
      "Thư viện phụ thuộc và thư mục phình lại. Tự chọn mục cần xóa.",
    "Review projects": "Xem dự án",
    "Finish checking project data": "Hoàn tất quét dữ liệu dự án",
    "Some folders could not be fully checked. Open Storage for a deeper scan.":
      "Một số thư mục chưa thể kiểm tra đầy đủ. Mở mục Dung lượng để quét sâu hơn.",
    "%@ in shutdown simulators": "%@ trong các simulator đã tắt",
    "Deleting a simulated device also removes its apps and data.":
      "Xóa thiết bị giả lập sẽ xóa luôn ứng dụng và dữ liệu bên trong.",
    "Review devices": "Xem thiết bị",

    // MARK: Old Files, Large Files, Simulators, Regrown & Developer Storage
    "3 months": "3 tháng",
    "6 months": "6 tháng",
    "1 year": "1 năm",
    "Downloads": "Tải về",
    "Screenshot": "Ảnh chụp",
    "All": "Tất cả",
    "Videos": "Video",
    "Images": "Ảnh",
    "Archives": "Tệp nén",
    "Folders": "Thư mục",
    "Other": "Khác",
    "Largest": "Lớn nhất",
    "Oldest": "Cũ nhất",
    "Booted": "Đang chạy",
    "Shutdown": "Đã tắt",
    "devices": "thiết bị",
    "folders": "thư mục",
    "removals": "lần dọn",
    "File type": "Loại tệp",
    "Search every drive": "Tìm trên mọi ổ đĩa",
    "Rank the largest files across all drives in Storage → Browse":
      "Xếp hạng các tệp lớn nhất trên mọi ổ đĩa tại Dung lượng → Duyệt tệp",
    "Undo": "Hoàn tác",
    "Files over 50 MB and folders over 300 MB in Downloads, Desktop, Documents, Movies, Pictures and Music. Git projects and apps are left out.":
      "Tệp trên 50 MB và thư mục trên 300 MB trong Downloads, Desktop, Documents, Movies, Pictures, Music. Bỏ qua dự án Git và ứng dụng.",
    "Measuring your folders…": "Đang đo các thư mục của bạn…",
    " · some folders not fully read": " · một số thư mục chưa đọc hết",
    "Nothing large in your folders": "Không có tệp quá lớn trong thư mục của bạn",
    "%d videos, images, archives and folders": "%d video, ảnh, tệp nén và thư mục",
    "Checks the item is unchanged and not open, then moves it to the Trash":
      "Kiểm tra mục chưa thay đổi và không đang mở, rồi chuyển vào Thùng rác",
    "Copy path": "Sao chép đường dẫn",
    "Folder": "Thư mục",
    "Video": "Video",
    "Image": "Ảnh",
    "Archive": "Tệp nén",
    "File": "Tệp",
    " · changed %@": " · sửa lần cuối %@",
    "Not opened or changed in": "Chưa mở hoặc sửa trong",
    "Age": "Thời gian",
    "Recheck each item, then move it to the Trash. You can undo right after.":
      "Kiểm tra lại từng mục rồi chuyển vào Thùng rác. Có thể hoàn tác ngay sau đó.",
    "Folders count only when nothing inside changed. Apps and items in use are skipped. Space is freed when you empty the Trash.":
      "Chỉ tính thư mục khi không có gì bên trong thay đổi. Bỏ qua ứng dụng và mục đang dùng. Dung lượng giải phóng khi dọn Thùng rác.",
    "1 kept item is hidden": "Đang ẩn 1 mục đã giữ lại",
    "%d kept items are hidden": "Đang ẩn %d mục đã giữ lại",
    "Show again": "Hiện lại",
    "Moving %d of %d to the Trash…": "Đang chuyển %d / %d vào Thùng rác…",
    "Open Trash": "Mở Thùng rác",
    "Checking Downloads and screenshots…": "Đang quét thư mục Tải về và ảnh chụp…",
    " · %d large folders not checked": " · chưa quét %d thư mục lớn",
    "Nothing older than %@": "Không có mục nào cũ hơn %@",
    "1 item unused for %@": "1 mục không dùng suốt %@",
    "%@ items unused for %@": "%@ mục không dùng suốt %@",
    "Move %@ to Trash": "Chuyển %@ mục vào Thùng rác",
    "Skipped %d.": "Đã bỏ qua %d mục.",
    "Nothing was moved.": "Không có mục nào được chuyển.",
    "Moved 1 item · %@ to the Trash.": "Đã chuyển 1 mục · %@ vào Thùng rác.",
    "Moved %d items · %@ to the Trash.": "Đã chuyển %d mục · %@ vào Thùng rác.",
    "%@ · last used %@": "%@ · dùng lần cuối %@",
    "Keep": "Giữ lại",
    "Leave this item out of the cleanup": "Loại mục này khỏi danh sách dọn",
    "Folders you remove appear here when they grow back":
      "Thư mục bạn đã xóa sẽ hiện ở đây khi chúng phình dung lượng lại",
    "Checking what grew back…": "Đang kiểm tra các thư mục phình lại…",
    "%d grew back · some folders not checked yet":
      "%d thư mục phình lại · còn một số thư mục chưa quét xong",
    "%d folders · none grew back": "%d thư mục · chưa có mục nào phình lại",
    "%d grew back": "%d thư mục phình lại",
    "Build output, dependencies, and caches rebuild on their own.":
      "Dữ liệu build, thư viện phụ thuộc và cache sẽ tự tạo lại khi chạy dự án.",
    "Review %d folders…": "Xem lại %d thư mục…",
    "Not measured": "Chưa đo",
    "Not back": "Chưa phình lại",
    "Prune…": "Dọn kho…",
    "Remove again…": "Xóa lại…",
    "Removed once": "Đã xóa 1 lần",
    "Removed %d×": "Đã xóa %d lần",
    " · %@ freed": " · đã giải phóng %@",
    "%@ · last %@": "%@ · gần nhất %@",
    "Prune the pnpm store?": "Dọn kho pnpm store?",
    "Remove %@ again?": "Xóa lại %@?",
    "folder": "thư mục",
    "Remove %d folders again?": "Xóa lại %d thư mục?",
    "%@ in store": "%@ trong kho",
    "Each folder is checked again for running builds before removal.":
      "Mỗi thư mục được kiểm tra lại build đang chạy trước khi xóa.",
    "Removed dependencies must be reinstalled before the next run.":
      "Thư viện phụ thuộc đã xóa sẽ cần cài lại trước lần chạy tới.",
    "pnpm removes only unused packages from its store.":
      "pnpm chỉ xóa các gói không còn dùng khỏi kho lưu trữ.",
    "%d removals measured on this Mac": "Đã ghi nhận %d lần dọn trên máy Mac này",
    "Delete a device’s apps and data": "Xóa ứng dụng và dữ liệu của một thiết bị giả lập",
    "%d devices · iOS runtimes stay installed":
      "%d thiết bị · các bản iOS runtime vẫn được giữ nguyên",
    "No simulated devices": "Không có thiết bị giả lập nào",
    "Reading simulated devices…": "Đang đọc danh sách thiết bị giả lập…",
    "%@ · %@. Permanently deletes this device’s apps and data. The iOS runtime stays installed.":
      "%@ · %@. Xóa vĩnh viễn ứng dụng và dữ liệu của thiết bị này. Bản iOS runtime vẫn được giữ lại.",
    "Delete device": "Xóa thiết bị",
    "Shut down": "Tắt máy",
    "Delete device…": "Xóa thiết bị…",
    "Delete device %@ %@": "Xóa thiết bị %@ %@",
    "Permanently delete this simulated device.": "Xóa vĩnh viễn thiết bị giả lập này.",
    "Scanning dependency folders…": "Đang quét thư mục thư viện phụ thuộc…",
    "No dependency folders match these filters": "Không có thư mục thư viện nào khớp bộ lọc",
    "Show next %d folders": "Xem tiếp %d thư mục",
    "%d project folders": "%d thư mục dự án",
    "Scanning project folders…": "Đang quét thư mục dự án…",
    "No dependency folders found": "Không tìm thấy thư mục thư viện phụ thuộc nào",
    "Status": "Trạng thái",
    "Can delete %d": "Xóa được %d",
    "In use %d": "Đang dùng %d",
    "All %d": "Tất cả %d",
    "Find a project or path": "Tìm dự án hoặc đường dẫn",
    "Any age": "Mọi thời điểm",
    "%d+ days": "%d+ ngày",
    "Sort": "Sắp xếp",
    "%d of %d matches · %@": "%d / %d kết quả · %@",
    "Select visible": "Chọn mục đang hiện",
    "Clear selection": "Bỏ chọn",
    "%d selected · %@": "Đã chọn %d · %@",
    "Deleting %d of %d": "Đang xóa %d / %d",
    "Review selected…": "Xem mục đã chọn…",
    "Delete selected items permanently?": "Xóa vĩnh viễn các mục đã chọn?",
    "%d items, %@. This cannot be undone. Rebuild and activity checks run before deletion; changed or busy items are skipped.":
      "%d mục, %@. Không thể hoàn tác. Hệ thống sẽ kiểm tra lại hoạt động trước khi xóa; các mục đang chạy hoặc mới thay đổi sẽ được bỏ qua.",
    "Delete permanently": "Xóa vĩnh viễn",
    "project changed": "sửa dự án",
    "Project activity could not be fully checked":
      "Chưa thể kiểm tra đầy đủ hoạt động của dự án",
    "%d running": "%d đang chạy",
    "%@ file data": "%@ dữ liệu tệp",
    "Hide running processes": "Ẩn tiến trình đang chạy",
    "Show running processes": "Hiện tiến trình đang chạy",
    "Space this folder consumes on the drive.": "Dung lượng thư mục này chiếm thực tế trên ổ đĩa.",
    "The drive reserves whole storage blocks for every file. Thousands of tiny dependency files can therefore consume more disk space than their file data.":
      "Ổ đĩa cấp phát theo từng khối (block) cho mỗi tệp. Hàng nghìn tệp thư viện siêu nhỏ có thể chiếm dung lượng đĩa lớn hơn kích thước dữ liệu thực.",
    "Processes using this project": "Tiến trình đang dùng dự án này",
    "Stop and select…": "Dừng và chọn…",
    "No listening ports": "Không mở cổng mạng",
    "Stop running processes?": "Dừng các tiến trình đang chạy?",
    "Stopping these listed processes can discard unsaved work. Dependencies are selected only after a rescan.":
      "Dừng các tiến trình này có thể làm mất dữ liệu chưa lưu. Thư viện sẽ chỉ được chọn sau khi quét lại.",
    "Stop and select": "Dừng và chọn",
    "Ports %@": "Cổng %@",
    "In use · protected: a dev server, Terminal, Codex, or another app is using the project.":
      "Đang dùng · được bảo vệ: dev server, Terminal, Codex hoặc ứng dụng khác đang mở dự án này.",
    "On disk is the space consumed. Tiny dependency files can use more space than their file data.":
      "Dung lượng trên đĩa là phần chiếm dụng thực tế. Nhiều tệp phụ thuộc nhỏ có thể tốn nhiều dung lượng đĩa hơn kích thước tệp.",
    "Selectable": "Có thể chọn",
    "This dependency folder can be selected and reinstalled from the project lockfile.":
      "Có thể chọn xóa thư mục này và cài lại chính xác từ lockfile của dự án.",
    "%@ cannot verify that this item is safe to delete automatically.":
      "%@ chưa thể xác minh mục này an toàn để xóa tự động.",
    "In use · protected": "Đang dùng · bảo vệ",
    "Lockfile missing": "Thiếu lockfile",
    "Not a project": "Không phải dự án",
    "A running process has this project open. Stop its dev server or task, then scan again.":
      "Có tiến trình đang mở dự án này. Hãy dừng dev server hoặc tác vụ đó rồi quét lại.",
    "No npm, pnpm, Yarn, or Bun lockfile was found, so an exact reinstall is not guaranteed.":
      "Không tìm thấy lockfile của npm, pnpm, Yarn hay Bun nên không đảm bảo cài lại y nguyên.",
    "No package.json was found for this dependency folder.":
      "Không tìm thấy package.json cho thư mục thư viện này.",
    "%@ reported by Docker · updated %@": "Docker báo %@ · cập nhật %@",
    "Reading images, containers, volumes, and build cache…":
      "Đang đọc image, container, volume và build cache…",
    "Docker Desktop is not installed": "Chưa cài đặt Docker Desktop",
    "Up to %@ eligible · dangling images and build cache":
      "Tối đa %@ có thể dọn · image thừa và build cache",
    "Deleting dangling Docker images and build cache…":
      "Đang xóa image thừa và build cache của Docker…",
    "Review Docker cleanup…": "Xem mục dọn Docker…",
    "Delete dangling Docker images and build cache?": "Xóa image thừa và build cache của Docker?",
    "Up to %@ is eligible. Tagged images, containers and database volumes are preserved. Actual free-space gain can differ.":
      "Tối đa %@ có thể thu hồi. Image đã gắn tag, container và volume cơ sở dữ liệu được giữ nguyên. Dung lượng trống thực tế có thể chênh lệch.",
    "Delete dangling images and cache": "Xóa image thừa & cache",
    "Docker images": "Docker image",
    "Containers": "Container",
    "Volumes": "Volume",
    "Build cache": "Build cache",
    "%d total · %d active": "Tổng %d · %d đang chạy",
    "Protected": "Được bảo vệ",
    "%@ Docker estimate": "Docker ước tính %@",

    // MARK: - Tray, Notifications & Background Load (idempotent turnOff)
    "BlitzClean settings": "Cài đặt BlitzClean",
    "%@ is already turned off. To turn it on again, move it back from LaunchAgents/%@.":
      "%@ đã được tắt trước đó. Để bật lại, hãy chuyển tệp từ LaunchAgents/%@ về chỗ cũ.",
    "Checking notification permission": "Đang kiểm tra quyền thông báo",
    "Notifications require the installed app": "Thông báo yêu cầu chạy từ bản ứng dụng đã cài đặt",
    "Notification request failed: %@": "Không thể yêu cầu quyền thông báo: %@",
    "Allow %@ in System Settings → Notifications":
      "Bật quyền cho %@ trong Cài đặt hệ thống → Thông báo",
    "Permission granted; enable banners in Notification Settings":
      "Đã cấp quyền; hãy bật biểu ngữ trong Cài đặt thông báo",
    "Alerts allowed · Focus and macOS settings still apply":
      "Đã bật cảnh báo · Chế độ Tập trung và cài đặt macOS vẫn áp dụng",
    "Notification could not be scheduled: %@": "Không thể gửi thông báo: %@",
    "Agent notification could not be scheduled: %@": "Không thể gửi thông báo agent: %@",
    "Disk notification could not be scheduled: %@": "Không thể gửi thông báo ổ đĩa: %@",
    "Test alert": "Cảnh báo thử nghiệm",
    "No memory left for another agent": "Không còn đủ RAM cho thêm agent nữa",
    "%d agent sessions use %@. The newest one pushes memory to disk and slows every app. Finish or pause one first.":
      "%d phiên agent đang dùng %@. Phiên mới nhất đẩy bộ nhớ sang đĩa và làm chậm mọi ứng dụng. Hãy dừng hoặc tạm dừng bớt 1 phiên trước.",
    "%@. Review storage and memory before starting another build.":
      "%@. Hãy kiểm tra ổ đĩa và RAM trước khi chạy thêm bản build.",
    "AI apps stay protected. Review %@ (%@ footprint). Check its work before quitting.":
      "Ứng dụng AI luôn được bảo vệ. Xem lại %@ (đang dùng %@). Kiểm tra công việc trước khi thoát.",
    "AI apps stay protected. Review running apps and projects to free memory; nothing closes automatically.":
      "Ứng dụng AI luôn được bảo vệ. Xem lại ứng dụng và dự án đang chạy để giải phóng RAM; không có gì tự động đóng.",
    "Test notification. Click Review memory to open your protected apps and suggestions.":
      "Thông báo thử nghiệm. Nhấn Kiểm tra RAM để mở danh sách ứng dụng được bảo vệ và gợi ý.",
    "Test notification scheduled; check your macOS banners or Notification Center":
      "Đã gửi thông báo thử; kiểm tra biểu ngữ hoặc Trung tâm thông báo macOS",

    // MARK: - Large File Review, Drive Source Browser & Media Export
    "%@ files": "%@ tệp",
    "Duplicates only": "Chỉ tệp trùng",
    "Select extra copies": "Chọn bản sao thừa",
    "No files match the current filters.": "Không có tệp nào khớp bộ lọc hiện tại.",
    "Show all sizes and types": "Hiện mọi kích thước và loại tệp",
    "Show more files": "Xem thêm tệp",
    "Recent exports · %d": "Bản xuất gần đây · %d",
    "Reveal": "Hiện tệp",
    "Media tools": "Công cụ media",
    "Find duplicates": "Tìm tệp trùng",
    "Export or join selected files…": "Xuất hoặc ghép tệp đã chọn…",
    "Move %d files to Trash?": "Chuyển %d tệp vào Thùng rác?",
    "Files remain recoverable in Finder's Trash. Space is reclaimed only after emptying Trash.":
      "Tệp vẫn khôi phục được trong Thùng rác của Finder. Dung lượng chỉ trống lại sau khi dọn Thùng rác.",
    "%@ files checked · %@": "Đã quét %@ tệp · %@",
    "scan finished": "đã quét xong",
    "scanning": "đang quét",
    "scan stopped": "đã dừng quét",
    "%@ locations could not be read": "Không thể đọc %@ vị trí",
    "Showing the 5,000 largest files found. Browse a folder to narrow the results.":
      "Đang hiển thị 5.000 tệp lớn nhất tìm thấy. Hãy duyệt thư mục cụ thể để thu hẹp kết quả.",
    "Saved results from %@": "Kết quả đã lưu từ %@",
    "Saved results from %@. Scan again to update every accessible location.":
      "Kết quả đã lưu từ %@. Quét lại để cập nhật toàn bộ vị trí có thể truy cập.",
    "Search file names or paths": "Tìm tên tệp hoặc đường dẫn",
    "Hide filters": "Ẩn bộ lọc",
    "Filters": "Bộ lọc",
    "Any size": "Mọi kích thước",
    "File filters": "Bộ lọc tệp",
    "Reset filters": "Đặt lại bộ lọc",
    "Type": "Loại",
    "Minimum size": "Kích thước tối thiểu",
    "Modified": "Ngày sửa",
    "1+ year": "1+ năm",
    "Newest": "Mới nhất",
    "Format": "Định dạng",
    "Select file": "Chọn tệp",
    "System or app file · view only": "Tệp hệ thống hoặc ứng dụng · chỉ xem",
    "Exact duplicate": "Trùng khớp hoàn toàn",
    "Keep at least one file from each duplicate group.":
      "Cần giữ lại ít nhất một tệp trong mỗi nhóm trùng lặp.",
    "Moved %d of %d files to Trash.": "Đã chuyển %d / %d tệp vào Thùng rác.",
    "All files": "Tất cả tệp",
    "Oldest first": "Cũ nhất trước",
    "Newest first": "Mới nhất trước",
    "Folder…": "Thư mục…",
    "Stop scan": "Dừng quét",
    "Join your recordings": "Ghép các bản ghi",
    "Create an optimized copy": "Tạo bản sao tối ưu",
    "Export": "Xuất tệp",
    "Compressed MP4": "MP4 nén",
    "Lossless PNG": "PNG không nén hao",
    "Join videos": "Ghép video",
    "Balanced quality, original resolution, main video and audio.":
      "Chất lượng cân bằng, giữ độ phân giải gốc cùng kênh hình và tiếng chính.",
    "High-quality JPEG. Transparency and animation are not supported.":
      "JPEG chất lượng cao. Không hỗ trợ nền trong suốt và ảnh động.",
    "Lossless PNG encoding. File size can increase.":
      "Mã hóa PNG không giảm chất lượng. Kích thước tệp có thể tăng.",
    "Join matching video formats in the order below without re-encoding.":
      "Ghép các video cùng định dạng theo thứ tự bên dưới mà không mã hóa lại.",
    "Move earlier": "Đưa lên trước",
    "Move later": "Đưa xuống sau",
    "Save new file to": "Lưu tệp mới vào",
    "Choose an output folder": "Chọn thư mục lưu",
    "Choose folder…": "Chọn thư mục…",
    "Creates a new file and keeps the originals. Extra disk space is required.":
      "Tạo tệp mới và giữ nguyên tệp gốc. Cần thêm dung lượng trống trên ổ đĩa.",
    "Export copy": "Xuất bản sao",
    "Save the new copy here. Originals stay in their current folders.":
      "Lưu bản sao mới tại đây. Tệp gốc vẫn giữ nguyên ở thư mục hiện tại.",
    "Comparing file contents. Large recordings can take up to two minutes.":
      "Đang so sánh nội dung tệp. Các bản ghi dung lượng lớn có thể mất tới 2 phút.",
    "%d exact duplicate groups. %d files skipped.":
      "Tìm thấy %d nhóm trùng khớp. Đã bỏ qua %d tệp.",
    "Comparison is partial; narrow the folder and try again.":
      "So sánh mới chỉ quét một phần; hãy thu hẹp thư mục và thử lại.",
    "Duplicate comparison cancelled.": "Đã hủy so sánh tệp trùng.",
    "Extra copies selected. One file in each group remains unselected. Review before moving to Trash.":
      "Đã chọn các bản sao thừa. Mỗi nhóm giữ lại 1 tệp gốc. Hãy kiểm tra trước khi chuyển vào Thùng rác.",
    "Exporting and checking playback…": "Đang xuất và kiểm tra khả năng phát…",
    "Saved %@. %@ → %@.": "Đã lưu %@. %@ → %@.",
    "Output is larger than the source.": "Tệp xuất lớn hơn tệp gốc.",
    "Export saved, but its history could not be saved. %@":
      "Đã lưu bản xuất, nhưng không ghi được vào lịch sử. %@",

    // MARK: - Drive Contents & Drive Cleanup Review
    "Categories": "Danh mục",
    "What grew?": "Mục nào tăng?",
    "Drive analysis": "Phân tích ổ đĩa",
    "Measuring · %@ files checked": "Đang đo · đã kiểm tra %@ tệp",
    "Scanned %@ · %@ files": "Đã quét %@ · %@ tệp",
    "Scanned %@ · %@ files · %d unreadable locations":
      "Đã quét %@ · %@ tệp · %d vị trí không đọc được",
    "Cleanup review will be ready when the scan finishes.":
      "Mục kiểm tra dọn dẹp sẽ sẵn sàng sau khi quét xong.",
    "All categories": "Tất cả danh mục",
    "Largest files · up to %d per category": "Tệp lớn nhất · tối đa %d tệp mỗi danh mục",
    "No allocated files found yet.": "Chưa tìm thấy tệp nào chiếm dung lượng.",
    "%@ outside measured files, including filesystem overhead and unreadable locations.":
      "%@ nằm ngoài phần đã đo, gồm dữ liệu hệ thống tệp và các vị trí không đọc được.",
    "Scan this drive to see what uses space.":
      "Quét ổ đĩa này để xem phần nào đang chiếm dung lượng.",
    "Top-level folders since %@": "Thư mục cấp cao nhất kể từ %@",
    "No measured folders grew between these scans.":
      "Không có thư mục nào tăng dung lượng giữa hai lần quét.",
    "Folders with incomplete measurements are excluded from this comparison.":
      "Các thư mục đo chưa đầy đủ được loại khỏi bảng so sánh này.",
    "Measuring folders for comparison…": "Đang đo thư mục để so sánh…",
    "Scan again after files change to see which folders grew.":
      "Quét lại sau khi tệp thay đổi để xem thư mục nào tăng dung lượng.",
    "Recordings": "Bản ghi",
    "Exports": "Bản xuất",
    "Other videos": "Video khác",
    "Audio": "Âm thanh",
    "Applications": "Ứng dụng",
    "Build data": "Dữ liệu build",
    "Archives and installers": "Tệp nén & bộ cài",
    "Other files": "Tệp khác",
    "The scan could not finish. Reconnect the drive or check folder access.":
      "Không thể hoàn tất quét. Hãy kết nối lại ổ đĩa hoặc kiểm tra quyền truy cập thư mục.",
    "Scan finished. Its comparison could not be saved.":
      "Đã quét xong nhưng không lưu được dữ liệu so sánh.",
    "Exact duplicates": "Tệp trùng khớp hoàn toàn",
    "Stop comparison": "Dừng so sánh",
    "Compare largest files": "So sánh các tệp lớn nhất",
    "Compares the contents of up to %d large files per category.":
      "So sánh nội dung tối đa %d tệp lớn mỗi danh mục.",
    "%d matching groups · %d skipped": "%d nhóm trùng · bỏ qua %d tệp",
    "%d matching groups · %d skipped · comparison incomplete":
      "%d nhóm trùng · bỏ qua %d tệp · so sánh chưa đầy đủ",
    "Keep · %@": "Giữ lại · %@",
    "Kept": "Đã giữ",
    "Review copy": "Xem bản sao",
    "Move this copy to Trash?": "Chuyển bản sao này vào Thùng rác?",
    "Keep %@. Space becomes available when the Trash is emptied.":
      "Giữ lại %@. Dung lượng sẽ trống sau khi dọn Thùng rác.",
    "Rebuildable folders": "Thư mục có thể tạo lại",
    "No matching build folders to review.": "Không có thư mục build nào cần xem lại.",
    "Review folder": "Xem thư mục",
    "Keep always": "Luôn giữ lại",
    "Choose a folder on %@.": "Hãy chọn một thư mục trên %@.",
    "Folders excluded from cleanup on this drive.":
      "Các thư mục được loại trừ khỏi dọn dẹp trên ổ đĩa này.",
    "Allow cleanup": "Cho phép dọn",
    "Copy kept. %@": "Đã giữ lại bản sao. %@",

    // MARK: - Git Worktrees Section
    "Git worktrees": "Git worktree",
    "Remove %d merged": "Xóa %d bản đã merge",
    "Looking for worktrees in your projects…": "Đang tìm worktree trong các dự án…",
    "No linked worktrees found": "Không tìm thấy worktree liên kết nào",
    "none fully merged": "chưa có bản nào merge hoàn toàn",
    "%d merged and safe to remove": "%d bản đã merge, an toàn để xóa",
    "%d project copies · %@ · also counted in the groups below":
      "%d bản sao dự án · %@ · cũng được tính trong các nhóm bên dưới",
    "Merged": "Đã merge",
    "In use": "Đang dùng",
    "from %@": "từ %@",
    "Remove %@": "Xóa %@",
    "Remove %@ anyway": "Vẫn xóa %@",
    "Removes the folder even though: %@. The branch and its commits stay.":
      "Xóa thư mục dù: %@. Nhánh và các commit vẫn được giữ nguyên.",
    "Show": "Hiện",
    "Has ignored files. Review them first.": "Có tệp bị Git bỏ qua. Hãy kiểm tra trước.",
    "Uncommitted or untracked files": "Có thay đổi chưa commit hoặc tệp mới",
    "Unmerged branch": "Nhánh chưa được merge",
    "Project is in use": "Dự án đang được dùng",
    "It holds files Git ignores, such as node_modules or build output.":
      "Thư mục chứa tệp Git bỏ qua như node_modules hoặc dữ liệu build.",
    "It has uncommitted or untracked files; they are deleted for good.":
      "Có thay đổi chưa commit hoặc tệp mới; chúng sẽ bị xóa vĩnh viễn.",
    "Its branch is not merged into the base branch yet.":
      "Nhánh này chưa được merge vào nhánh gốc.",
    "%@ The branch and its commits stay, so committed work can be checked out again.":
      "%@ Nhánh và các commit vẫn giữ nguyên nên có thể checkout lại phần đã commit.",
    "Git checks again that each is merged and has no local changes, then removes the folder. Branches stay.":
      "Git sẽ kiểm tra lại từng mục đã merge và không có thay đổi cục bộ trước khi xóa thư mục. Các nhánh được giữ nguyên.",
    "Remove worktree %@?": "Xóa worktree %@?",
    "Remove %d merged worktrees?": "Xóa %d worktree đã merge?",
    "Frees up to %@.": "Giải phóng tối đa %@.",
    "Remove anyway": "Vẫn xóa",

    // MARK: - Drive Breakdown Catalog, Guidance, Removal Outcomes
    "%@ · %@ · click to see it": "%@ · %@ · bấm để xem",
    "The system itself and its update data": "Hệ điều hành và dữ liệu cập nhật",
    "Swap": "Bộ nhớ hoán đổi (Swap)",
    "Memory written to disk · shrinks when memory frees up or after a restart":
      "Bộ nhớ ghi tạm ra đĩa · tự giảm khi RAM trống hơn hoặc sau khi khởi động lại",
    "System Data": "Dữ liệu hệ thống",
    "Snapshots, indexes and folders macOS does not let apps read":
      "Bản chụp (snapshot), chỉ mục và thư mục macOS không cho ứng dụng đọc",
    "Xcode build data": "Dữ liệu build Xcode",
    "DerivedData · Xcode rebuilds it on the next build":
      "DerivedData · Xcode tự tạo lại ở lần build tới",
    "Device debug symbols": "Dữ liệu gỡ lỗi thiết bị",
    "Xcode downloads them again when a device connects":
      "Xcode sẽ tự tải lại khi kết nối thiết bị",
    "App caches": "Bộ nhớ đệm ứng dụng",
    "Apps rebuild them · files open in an app are skipped":
      "Ứng dụng tự tạo lại · tệp đang mở sẽ được bỏ qua",
    "Command-line tool caches": "Bộ nhớ đệm công cụ CLI",
    "~/.cache · downloaded again when a tool needs it":
      "~/.cache · công cụ sẽ tự tải lại khi cần",
    "Package manager caches": "Bộ nhớ đệm trình quản lý gói",
    "npm, pnpm, Gradle, Bun and Cargo downloads · fetched again on install":
      "Gói tải về của npm, pnpm, Gradle, Bun và Cargo · sẽ tải lại khi cài đặt",
    "Temporary files": "Tệp tạm",
    "Left by apps and tools · items used in the last 6 hours stay":
      "Tệp tạm của ứng dụng và công cụ · mục dùng trong 6 giờ qua được giữ lại",
    "Logs": "Nhật ký (Logs)",
    "Diagnostic logs older than a day": "Nhật ký chẩn đoán cũ hơn 1 ngày",
    "Xcode archives": "Bản lưu trữ Xcode (Archives)",
    "Needed to read crash reports of builds you shipped":
      "Cần thiết để đọc báo cáo sự cố của các bản phát hành",
    "Simulator devices": "Thiết bị giả lập (Simulator)",
    "Simulated iPhones with their apps and data · Xcode creates new ones when needed":
      "iPhone giả lập cùng ứng dụng và dữ liệu · Xcode tự tạo mới khi cần",
    "Simulator caches": "Bộ nhớ đệm Simulator",
    "Rebuilt when a simulator boots": "Tự tạo lại khi khởi động trình giả lập",
    "Simulator system files": "Tệp hệ thống Simulator",
    "Shared simulator caches kept by macOS": "Bộ nhớ đệm Simulator dùng chung do macOS quản lý",
    "Codex temporary files": "Tệp tạm Codex",
    "Scratch files from finished Codex tasks · unused for a day":
      "Tệp tạm từ tác vụ Codex đã xong · không dùng hơn 1 ngày",
    "Codex worktrees": "Worktree của Codex",
    "Project copies made by Codex · check for unmerged work":
      "Bản sao dự án do Codex tạo · kiểm tra phần chưa merge",
    "Codex chat history": "Lịch sử chat Codex",
    "Past sessions · deleting removes them from Codex":
      "Các phiên trước · xóa sẽ gỡ khỏi Codex",
    "Codex app data": "Dữ liệu ứng dụng Codex",
    "Settings, databases and plugins": "Cài đặt, cơ sở dữ liệu và plugin",
    "Claude desktop": "Claude Desktop",
    "Includes its virtual machine · manage in Claude":
      "Gồm cả máy ảo bên trong · hãy quản lý trong Claude",
    "Chats, plugins and settings": "Đoạn chat, plugin và cài đặt",
    "Images and build cache can be cleaned · volumes are kept":
      "Có thể dọn image và build cache · volume được giữ nguyên",
    "Colima and Lima VMs": "Máy ảo Colima và Lima",
    "Linux VM disks used by Docker · clean images through Docker":
      "Ổ đĩa máy ảo Linux cho Docker · hãy dọn image qua Docker",
    "Manage its data in OrbStack": "Quản lý dữ liệu trong OrbStack",
    "Installers and saved files": "Bộ cài đặt và tệp đã tải về",
    "Desktop": "Màn hình nền (Desktop)",
    "Files on your desktop": "Tệp trên màn hình nền",
    "Documents": "Tài liệu (Documents)",
    "Your documents": "Tài liệu cá nhân của bạn",
    "Pictures": "Hình ảnh (Pictures)",
    "Includes the Photos library": "Bao gồm thư viện Ảnh (Photos)",
    "Movies": "Phim (Movies)",
    "Videos and project files": "Video và tệp dự án dựng phim",
    "Music": "Nhạc (Music)",
    "Music and audio projects": "Nhạc và dự án âm thanh",
    "Shared folder": "Thư mục dùng chung",
    "Files downloaded to this Mac": "Tệp đã tải về máy Mac này",
    "Messages": "Tin nhắn (Messages)",
    "Attachments · Messages › Settings can delete old conversations":
      "Tệp đính kèm · Tin nhắn › Cài đặt có thể xóa hội thoại cũ",
    "Mail": "Thư (Mail)",
    "Downloaded mailboxes and attachments": "Hộp thư và tệp đính kèm đã tải về",
    "Media from chats · Settings › Storage in WhatsApp":
      "Ảnh/video từ tin nhắn · vào Cài đặt › Lưu trữ trong WhatsApp",
    "Already deleted · emptying frees the space":
      "Đã xóa tạm · dọn sạch sẽ giải phóng dung lượng",
    "Homebrew packages": "Gói Homebrew",
    "Command-line tools · brew cleanup removes old versions":
      "Công cụ dòng lệnh · chạy brew cleanup để xóa bản cũ",
    "Project dependencies": "Thư viện phụ thuộc dự án",
    "node_modules · reinstalled by your package manager":
      "node_modules · trình quản lý gói sẽ cài lại khi cần",
    "Project build output": "Dữ liệu build dự án",
    ".next, .build, DerivedData and Pods inside projects · rebuilt on the next build":
      ".next, .build, DerivedData và Pods trong dự án · tự tạo lại ở lần build tới",
    "Files in your home folder": "Tệp trong thư mục người dùng",
    "Other Library data": "Dữ liệu Library khác",
    "Smaller app folders in ~/Library": "Các thư mục ứng dụng nhỏ hơn trong ~/Library",
    "Shared app data": "Dữ liệu ứng dụng dùng chung",
    "/Library · installed for every user": "/Library · cài đặt cho mọi người dùng",
    "iOS simulator": "Trình giả lập iOS",
    "Simulator version %@ · its simulated devices go with it":
      "Phiên bản Simulator %@ · các thiết bị giả lập đi kèm cũng sẽ bị xóa",
    "Application": "Ứng dụng",
    "Folder in Applications": "Thư mục trong Ứng dụng",
    "Folder in your home folder": "Thư mục trong thư mục cá nhân",
    "Left over from an app that is no longer installed":
      "Dữ liệu sót lại của ứng dụng đã gỡ cài đặt",
    "%d caches": "%d bộ nhớ đệm",
    "%@ moved to Trash. Empty Trash to free its space.":
      "Đã chuyển %@ vào Thùng rác. Dọn Thùng rác để giải phóng dung lượng.",
    "Deleted %@ from %@.": "Đã xóa %@ khỏi %@.",
    "%@: nothing could be deleted.": "%@: không xóa được mục nào.",
    "%d in use by an app kept.": "Giữ lại %d mục đang được ứng dụng sử dụng.",
    "%d used recently kept.": "Giữ lại %d mục mới dùng gần đây.",
    "%d protected by macOS kept.": "Giữ lại %d mục được macOS bảo vệ.",
    "Couldn't check which files apps have open: %@. Nothing was deleted.":
      "Không kiểm tra được tệp đang mở: %@. Chưa có mục nào bị xóa.",
    "Couldn't read installed iOS simulator versions: %@.":
      "Không đọc được các phiên bản iOS Simulator đã cài: %@.",
    "Couldn't read installed iOS simulator versions: %@. Nothing was deleted.":
      "Không đọc được các phiên bản iOS Simulator đã cài: %@. Chưa có mục nào bị xóa.",
    "macOS blocked access to the Trash. Allow Full Disk Access in Settings, or empty it in Finder.":
      "macOS chặn truy cập Thùng rác. Hãy cấp Quyền truy cập toàn ổ đĩa trong Cài đặt, hoặc dọn trực tiếp trong Finder.",
    "The app for this data is installed again, so it was kept.":
      "Ứng dụng của dữ liệu này đã được cài lại nên mục này được giữ nguyên.",
    "macOS kept it: %@": "macOS giữ lại mục này: %@",
    "Could not read simulator devices. Check that Xcode is installed.":
      "Không đọc được danh sách thiết bị giả lập. Kiểm tra lại cài đặt Xcode.",
    "This iOS version changed since the scan. Scan again.":
      "Phiên bản iOS này đã thay đổi kể từ lần quét trước. Hãy quét lại.",
    "macOS kept iOS %@. Couldn't read installed iOS simulator versions after registering it again: %@.":
      "macOS vẫn giữ iOS %@. Không đọc được danh sách phiên bản Simulator sau khi đăng ký lại: %@.",
    "macOS protects iOS %@. Removing it needs about %@ of free space first. Free some space, then try again.":
      "macOS bảo vệ iOS %@. Cần trống khoảng %@ trước khi xóa. Hãy dọn bớt dung lượng rồi thử lại.",
    "macOS kept iOS %@. Remove it in Xcode › Settings › Components.":
      "macOS vẫn giữ iOS %@. Hãy xóa trong Xcode › Settings › Components.",
    "This app cannot be removed here.": "Không thể gỡ ứng dụng này tại đây.",
    "Quit %@ first, then delete it.": "Hãy thoát %@ trước rồi mới xóa.",
    "%@ was kept: %@": "Đã giữ lại %@: %@",

    // MARK: - Storage Guidance & Removal Gate
    "Kept · %@": "Giữ lại · %@",
    "Git history · keep with the project": "Lịch sử Git · giữ cùng dự án",
    "Managed by macOS · do not remove here": "Do macOS quản lý · không xóa tại đây",
    "Simulator data · use device cleanup": "Dữ liệu Simulator · dùng mục dọn thiết bị",
    "Application bundle · uninstall from Inventory": "Gói ứng dụng · gỡ trong mục Ứng dụng",
    "Docker data · clean through Docker, keep databases":
      "Dữ liệu Docker · dọn qua Docker, giữ nguyên cơ sở dữ liệu",
    "Codex history and app data · keep": "Lịch sử và dữ liệu Codex · giữ lại",
    "Claude app or VM data · manage in Claude": "Dữ liệu hoặc máy ảo Claude · quản lý trong Claude",
    "Project cache · check rebuild and running processes":
      "Cache dự án · kiểm tra build lại và tiến trình đang chạy",
    "Cache · check age and activity before cleaning":
      "Bộ nhớ đệm · kiểm tra thời gian và mức dùng trước khi dọn",
    "Credentials or project configuration · keep": "Khóa bảo mật hoặc cấu hình dự án · giữ lại",
    "App data · review in its owning app": "Dữ liệu ứng dụng · kiểm tra trong ứng dụng gốc",
    "System data · keep": "Dữ liệu hệ thống · giữ lại",
    "Installer · Trash if installation is finished":
      "Bộ cài đặt · có thể bỏ Thùng rác nếu đã cài xong",
    "Review first · may contain originals or project files":
      "Kiểm tra trước · có thể chứa tệp gốc hoặc tệp dự án",
    "Rebuildable · checks passed; checked again before deletion":
      "Có thể tạo lại · đã đạt kiểm tra; sẽ kiểm tra lại lần nữa trước khi xóa",
    "Git history · kept; remove the whole project or run git gc":
      "Lịch sử Git · được giữ lại; hãy xóa cả dự án hoặc chạy git gc",
    "Top-level drive folder · open it to remove what is inside":
      "Thư mục gốc ổ đĩa · hãy mở vào trong để xóa từng mục",
    "Home folder · kept": "Thư mục người dùng · được giữ lại",
    "Standard folder · open it to remove what is inside":
      "Thư mục hệ thống chuẩn · hãy mở vào trong để xóa từng mục",

    // MARK: - Dev Process & Simulator Service Outcomes
    "Stopped %@; its %@ is free again.": "Đã dừng %@; giải phóng lại %@.",
    "Resumed %@.": "Đã tiếp tục %@.",
    "%@: %d processes resumed.": "%@: đã tiếp tục %d tiến trình.",
    "%@: %d processes suspended; RAM is still held.":
      "%@: đã tạm dừng %d tiến trình; RAM vẫn đang được giữ.",
    "Action incomplete. %d processes remain; refresh and review.":
      "Thao tác chưa hoàn tất. Còn %d tiến trình; hãy làm mới và kiểm tra lại.",
    "This project is set to Keep running.": "Dự án này đang bật chế độ Giữ chạy.",
    "This project is set to Keep running. Change it in Projects before stopping a process.":
      "Dự án này đang bật Giữ chạy. Hãy tắt trong mục Dự án trước khi dừng tiến trình.",
    "This project is set to Keep running. Change it in Projects before stopping servers.":
      "Dự án này đang bật Giữ chạy. Hãy tắt trong mục Dự án trước khi dừng server.",
    "Processes changed or are protected. Refresh to try again.":
      "Tiến trình đã thay đổi hoặc được bảo vệ. Làm mới để thử lại.",
    "Stopped %d development processes.": "Đã dừng %d tiến trình phát triển.",
    "Partially stopped: %d workers remain or restarted.":
      "Mới dừng một phần: còn %d tiến trình hoặc đã tự khởi động lại.",
    "%@ changed or exited. The list is refreshed.":
      "%@ đã thay đổi hoặc thoát. Danh sách đã được làm mới.",
    "%@ now runs in the background: it only gets CPU that nothing else needs.":
      "%@ hiện chạy ở chế độ nền: chỉ dùng CPU khi các ứng dụng khác không cần.",
    "%@ runs at normal priority again.": "%@ đã trở lại mức ưu tiên bình thường.",
    "%@ paused · CPU stopped, %@ RAM still held. Resume when you want it back.":
      "Đã tạm dừng %@ · dừng CPU, vẫn giữ %@ RAM. Bấm Tiếp tục khi cần dùng lại.",
    "Pause requested for %@. Some local processes have not stopped yet.":
      "Đã gửi lệnh tạm dừng cho %@. Một số tiến trình cục bộ chưa dừng hẳn.",
    "%@ resumed": "Đã tiếp tục %@",
    "Resume requested for %@. Checking the local processes.":
      "Đã gửi lệnh tiếp tục cho %@. Đang kiểm tra các tiến trình cục bộ.",
    "%@ force quit · it was using %@": "Đã buộc thoát %@ · trước đó dùng %@",
    "%@ quit · it was using %@": "Đã thoát %@ · trước đó dùng %@",
    "%@ force quit": "Đã buộc thoát %@",
    "%@ quit": "Đã thoát %@",
    "Nothing was quit. Couldn't read the background jobs macOS manages: %@.":
      "Chưa thoát mục nào. Không đọc được các tác vụ nền macOS quản lý: %@.",
    "The process": "Tiến trình",
    "%@ was not quit: it exited, changed, or is protected. The list is refreshed.":
      "Chưa thoát %@: tiến trình đã kết thúc, thay đổi hoặc được bảo vệ. Danh sách đã làm mới.",
    "Quit %d of %d leftover processes": "Đã thoát %d / %d tiến trình dư thừa",
    "%d still running": "%d vẫn đang chạy",
    "%d exited, changed, or protected": "%d đã thoát, thay đổi hoặc được bảo vệ",
    "Couldn't read simulator devices: %@. Check that Xcode is installed, then refresh.":
      "Không đọc được danh sách thiết bị giả lập: %@. Kiểm tra lại Xcode rồi làm mới.",
    "This device has no valid identifier. Refresh before trying again.":
      "Thiết bị này không có mã định danh hợp lệ. Hãy làm mới trước khi thử lại.",
    "The selected device changed or was removed. Refresh before trying again.":
      "Thiết bị đã chọn vừa thay đổi hoặc bị xóa. Hãy làm mới trước khi thử lại.",
    "Shut down %@ before deleting its apps and data.":
      "Hãy tắt %@ trước khi xóa ứng dụng và dữ liệu của nó.",
    "%@ is already shut down.": "%@ đã được tắt trước đó.",
    "%@ is changing state. Wait and refresh before trying again.":
      "%@ đang chuyển trạng thái. Hãy chờ một lát và làm mới rồi thử lại.",
    "%@ deleted. The iOS runtime stays installed.":
      "Đã xóa %@. Bản iOS runtime vẫn được giữ nguyên.",
    "%@ shut down.": "Đã tắt %@.",
    "%@ has not finished deleting. Refresh to check its state.":
      "%@ chưa xóa xong. Làm mới để kiểm tra trạng thái.",
    "%@ has not finished shutting down. Refresh to check its state.":
      "%@ chưa tắt xong. Làm mới để kiểm tra trạng thái.",
    "Could not delete %@. Apple’s simulator service returned %d. Refresh and try again.":
      "Không thể xóa %@. Dịch vụ Simulator của Apple trả mã %d. Làm mới và thử lại.",
    "Could not shut down %@. Apple’s simulator service returned %d. Refresh and try again.":
      "Không thể tắt %@. Dịch vụ Simulator của Apple trả mã %d. Làm mới và thử lại.",

    // MARK: - Memory Risk, Disk Risk, Disk Assessment & App Quit Outcomes
    "Memory back to normal": "RAM đã trở lại bình thường",
    "Memory use rising": "Mức dùng RAM đang tăng",
    "Memory running low": "RAM sắp cạn",
    "Memory almost full": "RAM gần đầy",
    "Disk reserve ready": "Dung lượng dự phòng ổ đĩa ổn định",
    "Disk reserve low": "Dung lượng dự phòng ổ đĩa thấp",
    "Disk filling up": "Ổ đĩa đang đầy dần",
    "target %@": "mục tiêu %@",
    "down %@ in %dm": "giảm %@ trong %d phút",
    "swap grew %@": "swap tăng %@",
    "%@ reserve in ~%dm at this rate": "đạt ngưỡng dự phòng %@ sau ~%d phút theo tốc độ này",
    "App is no longer running; refresh the list": "Ứng dụng không còn chạy; hãy làm mới danh sách",
    "App changed since the scan; refresh before quitting":
      "Ứng dụng đã thay đổi kể từ lần quét; hãy làm mới trước khi thoát",
    "macOS system apps and %@ stay open": "Ứng dụng hệ thống macOS và %@ luôn được giữ mở",
    "%@ stays running during rescue": "%@ luôn chạy trong quá trình giải cứu",
    "macOS system app": "Ứng dụng hệ thống macOS",
    "AI app and its workers stay running":
      "Ứng dụng AI và các tiến trình của nó luôn được giữ chạy",
    "Terminal sessions may contain running work": "Phiên Terminal có thể đang chạy công việc",
    "You pinned this app to keep running": "Bạn đã ghim giữ chạy ứng dụng này",
    "This app is currently in use": "Ứng dụng này đang được sử dụng",
    "%@ declined the quit request; its work stays open":
      "%@ đã từ chối yêu cầu thoát; công việc của ứng dụng vẫn mở",
    "Waiting for %@; respond to any save dialog":
      "Đang chờ %@; hãy xử lý hộp thoại lưu nếu có",
    "%@ is still open. Answer its save dialog, or use Force Quit.":
      "%@ vẫn đang mở. Hãy xử lý hộp thoại lưu hoặc dùng Buộc thoát.",
    "%@ quit · available memory %@": "Đã thoát %@ · RAM trống %@",

    // MARK: - About Us & Đmobi Brand
    "About Us": "Về chúng tôi",
    "About Us…": "Về chúng tôi…",
    "About BlitzClean": "Giới thiệu BlitzClean",
    "%@ (%@)": "%@ (%@)",
    "%@ %@ · %@ (%@) · Licenses": "%@ %@ · %@ (%@) · Bản quyền & Giấy phép",
    "Version %@": "Phiên bản %@",
    "%@ · %@ · Local-first Mac utility": "%@ · %@ · Công cụ Mac chạy cục bộ",
    "Copy version info": "Sao chép thông tin",
    "Copied": "Đã sao chép",
    "Copy app version and macOS environment for support.":
      "Sao chép phiên bản ứng dụng và môi trường macOS để gửi hỗ trợ.",
    "Monitoring and cleanup run locally on your Mac. Optional AI Advisor diagnosis sends only your question and a sanitized system summary to your chosen provider.":
      "Theo dõi và dọn dẹp chạy hoàn toàn cục bộ trên máy Mac của bạn. Chẩn đoán AI (tùy chọn) chỉ gửi câu hỏi và bản tóm tắt hệ thống đã lọc dữ liệu nhạy cảm tới nhà cung cấp bạn chọn.",
    "Building & publishing applied AI and practical software products across macOS, Mobile, Smart TV, and Web.":
      "Nghiên cứu, phát triển và xuất bản sản phẩm phần mềm & AI ứng dụng trên macOS, Mobile, Smart TV và Web.",
    "© %d %@ (%@). All rights reserved.": "© %d %@ (%@). Bảo lưu mọi quyền.",
    "Est. %d": "Thành lập %d",
    "%@ · Tax ID %@": "%@ · MST %@",
    "Official website": "Website chính thức",
    "Visit": "Truy cập",
    "Contact & support": "Liên hệ & hỗ trợ",
    "Copy": "Sao chép",
    "Email": "Gửi email",
    "More from Đmobi": "Sản phẩm khác của Đmobi",
    "Proprietary AI & cross-platform products": "Sản phẩm AI & đa nền tảng do Đmobi phát triển",
    "Copyright & licenses": "Bản quyền & giấy phép",
    "Built and customized by Đmobi on open-source MIT foundations. Original license notices and attributions are preserved below.":
      "Được phát triển và tùy biến bởi Đmobi trên nền mã nguồn mở MIT. Các thông báo bản quyền và ghi nhận nguồn gốc được giữ đầy đủ bên dưới.",
    "Open-source acknowledgments": "Ghi nhận mã nguồn mở",
    "View license": "Xem giấy phép",
    "Hide license": "Ẩn giấy phép",
    "Vietnam (QR)": "Việt Nam (QR)",
    "International (PayPal)": "Quốc tế (PayPal)",
    "Support Đmobi": "Ủng hộ Đmobi",
    "BlitzClean is free to use. If it saves you time, you can support ongoing development.":
      "BlitzClean miễn phí sử dụng. Nếu ứng dụng hữu ích, bạn có thể ủng hộ đội ngũ Đmobi tiếp tục phát triển.",
    "Donation method": "Phương thức ủng hộ",
    "Vietnam bank QR code": "Mã QR ngân hàng Việt Nam",
    "Loading QR…": "Đang tải mã QR…",
    "QR unavailable offline": "Chưa tải được mã QR",
    "Retry": "Thử lại",
    "Scan with any Vietnamese banking app": "Quét bằng ứng dụng ngân hàng Việt Nam",
    "Bank": "Ngân hàng",
    "Account holder": "Chủ tài khoản",
    "Account number": "Số tài khoản",
    "Transfer note": "Nội dung chuyển khoản",
    "International donation via PayPal": "Ủng hộ quốc tế qua PayPal",
    "Opens PayPal securely in your browser.": "Mở trang PayPal an toàn trên trình duyệt của bạn.",
    "Donate via PayPal": "Ủng hộ qua PayPal",

    // MARK: - File Safety and Keychain Errors
    "This path is not a plain location on disk, so it was kept.":
      "Đường dẫn không hợp lệ nên mục này được giữ lại.",
    "A folder above this item is a link, so it was kept.":
      "Thư mục cha là liên kết nên mục này được giữ lại.",
    "This item is already gone.": "Mục này không còn tồn tại.",
    "This item changed since it was checked. Scan again before removing it.":
      "Mục này đã thay đổi. Hãy quét lại trước khi xóa.",
    "This volume is read-only.": "Ổ đĩa này chỉ cho phép đọc.",
    "This location is protected by Keep always in drive cleanup.":
      "Vị trí này được bảo vệ bởi Luôn giữ lại trong mục dọn ổ đĩa.",
    "Mounted volume · eject it in Finder": "Ổ đĩa đang gắn · hãy tháo trong Finder",
    "It changed since the scan.": "Mục này đã thay đổi kể từ lần quét.",
    "It was opened or changed since the scan.": "Mục này đã được mở hoặc sửa kể từ lần quét.",
    "It is open in another app.": "Mục này đang mở trong ứng dụng khác.",
    "The open-file check could not finish.": "Chưa kiểm tra xong các tệp đang mở.",
    "Could not access the API key in Keychain (error %d). Unlock Keychain and try again.":
      "Không truy cập được API key trong Keychain (lỗi %d). Hãy mở khóa Keychain rồi thử lại.",

    // MARK: - Overview Safe Quick Actions
    "Safe quick actions": "Có thể làm ngay & an toàn",
    "Safe to run right now · no personal files touched":
      "Chạy ngay an toàn · không đụng tệp cá nhân",
    "%@ · Apps, data and iOS runtimes stay untouched.":
      "%@ · Ứng dụng, dữ liệu và iOS runtime được giữ nguyên.",
    "%d booted": "%d đang bật",
    "Up to %@": "Tối đa %@",
    "%d folders": "%d thư mục",
    "Clean rebuildable caches": "Dọn bộ nhớ đệm có thể tạo lại",
    "%@ · Open and recent files are kept.": "%@ · Tệp đang mở và mới dùng được giữ lại.",
    "Clean…": "Dọn…",
    "Prune Docker build cache & dangling images": "Dọn cache build & image dư của Docker",
    "Containers, volumes and tagged images stay untouched.":
      "Container, volume và image đã gắn tag được giữ nguyên.",
    "%@ · Stops Spotlight from re-indexing caches.":
      "%@ · Ngăn Spotlight liên tục quét lại thư mục cache.",
    "Run %@ in background": "Chuyển %@ sang chạy nền",
    "Lowers CPU priority so your apps stay responsive · reversible anytime.":
      "Hạ mức ưu tiên CPU để ứng dụng khác mượt hơn · có thể hoàn tác bất cứ lúc nào.",
    "Could not read Simulator status. Refresh to retry.":
      "Không đọc được trạng thái Simulator. Bấm Làm mới để thử lại.",
    "Could not shut down booted simulators. Check Simulator or refresh.":
      "Không thể tắt trình giả lập đang bật. Hãy kiểm tra Simulator hoặc làm mới.",
    "Shut down 1 simulator (%@).": "Đã tắt 1 trình giả lập (%@).",
    "Shut down %d simulators (%@).": "Đã tắt %d trình giả lập (%@).",
    "Shut down %d simulators (%@); %d could not be shut down.":
      "Đã tắt %d trình giả lập (%@); %d thiết bị chưa tắt được.",
    "Docker reported %@ reclaimed. Containers and volumes were preserved.":
      "Docker đã giải phóng %@. Container và volume được giữ nguyên.",
    "Docker CLI is not installed.": "Chưa cài đặt Docker CLI.",
    "Docker cleanup requires a local Unix socket. Remote contexts are not supported.":
      "Dọn Docker yêu cầu Unix socket cục bộ. Không hỗ trợ context từ xa.",
    "Docker did not complete the request (%@). Try again after opening Docker.":
      "Docker không hoàn tất yêu cầu (%@). Hãy mở Docker rồi thử lại.",
    "no answer": "không phản hồi",
    "Docker Desktop is not available.": "Docker Desktop hiện không khả dụng.",
    "Docker error: %@": "Lỗi Docker: %@",
    "Docker returned an unreadable storage report.":
      "Docker trả về báo cáo dung lượng không đọc được.",
  ]
}
