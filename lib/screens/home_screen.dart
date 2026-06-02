import 'package:flutter/material.dart';
import 'package:notification_listener_service/notification_event.dart';
import '../view_models/home_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// WidgetsBindingObserver để theo dõi khi user quay lại app từ Settings
class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final HomeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = HomeViewModel();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Tự động được gọi khi người dùng quay lại app (sau khi cấp quyền)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _viewModel.retryIfNeeded();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Thông Báo Giọng Nói'),
            centerTitle: true,
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            elevation: 4,
          ),
          body: _viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildStatusCard(),
                      const SizedBox(height: 24),
                      const Text(
                        'Lịch sử thông báo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: _viewModel.notifications.isEmpty
                            ? _buildEmptyState()
                            : _buildNotificationList(),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  _viewModel.hasPermission ? Icons.check_circle : Icons.warning,
                  color: _viewModel.hasPermission ? Colors.green : Colors.orange,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _viewModel.hasPermission
                        ? 'Quyền đọc thông báo'
                        : 'Chưa có quyền truy cập thông báo',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (!_viewModel.hasPermission) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _viewModel.requestPermission(),
                icon: const Icon(Icons.settings),
                label: const Text('Cấp quyền ngay'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 45),
                ),
              ),
            ] else ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _viewModel.requestPermission(),
                icon: const Icon(Icons.refresh),
                label: const Text('Khởi động lại Quyền'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.indigo,
                  side: const BorderSide(color: Colors.indigo),
                  minimumSize: const Size(double.infinity, 45),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Chưa nhận được thông báo nào',
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationList() {
    return ListView.separated(
      itemCount: _viewModel.notifications.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final NotificationModel event = _viewModel.notifications[index];
        final String packageName = event.packageName;
        final String title = event.title;
        final String content = event.content;

        // Nhận diện tên app và màu sắc dựa trên package name
        Color appColor = Colors.orange;
        String appName = packageName;
        IconData fallbackIcon = Icons.message;

        if (packageName.contains('orca')) {
          appColor = Colors.blue;
          appName = 'Messenger';
          fallbackIcon = Icons.messenger;
        } else if (packageName.contains('katana')) {
          appColor = Colors.blueAccent;
          appName = 'Facebook';
          fallbackIcon = Icons.facebook;
        } else if (packageName.contains('zalo')) {
          appColor = Colors.lightBlue;
          appName = 'Zalo';
          fallbackIcon = Icons.chat;
        } else if (packageName.contains('instagram')) {
          appColor = Colors.pink;
          appName = 'Instagram';
          fallbackIcon = Icons.camera_alt;
        } else if (packageName.contains('bank') || packageName.contains('mbmobile') || packageName.contains('tpb')) {
          appColor = Colors.green;
          appName = 'Ngân Hàng';
          fallbackIcon = Icons.account_balance;
        }

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: appColor.withOpacity(0.1),
            // Hiển thị icon thật của app nếu có, nếu không dùng icon fallback
            child: event.appIcon != null
                ? ClipOval(
                    child: Image.memory(
                      event.appIcon!,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                    ),
                  )
                : Icon(fallbackIcon, color: appColor, size: 24),
          ),
          title: Text(
            '$title: $content',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            'Từ: $appName',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        );
      },
    );
  }
}