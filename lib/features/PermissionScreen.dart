import 'package:astrologer_app/service/PermissionService.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:astrologer_app/features/account/LoginScreen.dart';
import 'package:astrologer_app/MainNavScreen.dart';
import 'package:astrologer_app/features/HomeScreen.dart';
import 'package:astrologer_app/service/localStorageService.dart';


class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _loading = false;

 Future<void> _enablePermissions() async {
  setState(() => _loading = true);

  await PermissionService.requestAllPermissions();
  final granted = await PermissionService.areAllPermissionsGranted();

  setState(() => _loading = false);

  if (!mounted) return;

  if (granted) {
    final loggedIn = await LocalStorageService().isLoggedIn();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => loggedIn ? MainNavScreen() : LoginScreen(),
      ),
      (route) => false,
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please allow all permissions to continue')),
    );
  }
}

  Widget _permissionTile(IconData icon, String title) {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.orange.withOpacity(0.15),
            child: Icon(icon, color: Colors.orange),
          ),
          const SizedBox(width: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              const Text(
                'Permissions Required',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'DivinIQ needs the following permissions to work properly',
                style: TextStyle(color: Colors.black54),
              ),

              const SizedBox(height: 30),

              _permissionTile(Icons.camera_alt, 'Camera'),
              _permissionTile(Icons.mic, 'Microphone'),
              _permissionTile(Icons.notifications, 'Notifications'),
              _permissionTile(Icons.folder, 'Files & Storage'),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _enablePermissions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFCD417),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text(
                          'Enable Permissions',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
