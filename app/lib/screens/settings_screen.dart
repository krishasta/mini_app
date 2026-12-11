import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';
import 'advanced_electrical_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _brokerController;
  late TextEditingController _portController;
  late TextEditingController _topicController;
  late TextEditingController _clientIdController;

  @override
  void initState() {
    super.initState();
    final config = context.read<PowerAnalyzerProvider>().config;
    _brokerController = TextEditingController(text: config.broker);
    _portController = TextEditingController(text: config.port.toString());
    _topicController = TextEditingController(text: config.topic);
    _clientIdController = TextEditingController(text: config.clientId);
  }

  @override
  void dispose() {
    _brokerController.dispose();
    _portController.dispose();
    _topicController.dispose();
    _clientIdController.dispose();
    super.dispose();
  }

  void _applyAndConnect() {
    final provider = context.read<PowerAnalyzerProvider>();
    final newConfig = provider.config.copyWith(
      broker: _brokerController.text.trim(),
      port: int.tryParse(_portController.text.trim()) ?? 1883,
      topic: _topicController.text.trim(),
      clientId: _clientIdController.text.trim(),
    );

    provider.connect(newConfig);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Connecting to ${newConfig.broker}:${newConfig.port}...'),
        backgroundColor: const Color(0xFF1C2030),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;
    final status = provider.connectionStatus;

    final cardBg = isDark ? const Color(0xFF1C2030) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF252A3D) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF1C2030);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Settings & MQTT',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: textMain,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // 1. MQTT Connection Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppTheme.neuRaised,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2DE2B0).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.settings_input_antenna, color: Color(0xFF2DE2B0), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'MQTT Connection',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textMain,
                            ),
                          ),
                        ],
                      ),
                      _buildStatusPill(status),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Broker & Port
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildTextField('Broker Host / IP', _brokerController, cardBg, cardBorder, textMain, textMuted),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 1,
                        child: _buildTextField('Port', _portController, cardBg, cardBorder, textMain, textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Topic
                  _buildTextField('Topic', _topicController, cardBg, cardBorder, textMain, textMuted),
                  const SizedBox(height: 12),

                  // Client ID
                  _buildTextField('Client ID', _clientIdController, cardBg, cardBorder, textMain, textMuted),
                  const SizedBox(height: 16),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2DE2B0),
                            foregroundColor: const Color(0xFF1C2030),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                          ),
                          onPressed: _applyAndConnect,
                          child: Text(
                            'Connect / Reconnect',
                            style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF6B6B),
                          side: const BorderSide(color: Color(0xFFFF6B6B)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        ),
                        onPressed: () => provider.disconnect(),
                        child: Text(
                          'Disconnect',
                          style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Simulation Button fallback
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      icon: const Icon(Icons.play_circle_outline, size: 16, color: Color(0xFF2DE2B0)),
                      label: Text(
                        'Run Test Simulation Mode (Dynamic)',
                        style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF2DE2B0)),
                      ),
                      onPressed: () {
                        provider.startSimulation();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Simulation test mode activated!')),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. PREFERENCES
            _buildSectionHeader('PREFERENCES', textMuted),
            const SizedBox(height: 10),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'User Profile',
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMain),
              ),
              subtitle: Text(
                '${provider.userName} · ${provider.userEmail}',
                style: GoogleFonts.nunito(fontSize: 10.5, color: textMuted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.userName,
                    style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF2DE2B0)),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.edit_outlined, size: 16, color: textMuted),
                ],
              ),
              onTap: () => _showEditProfileDialog(context, provider),
            ),
            const Divider(height: 1),
            _buildSwitchTile('Dark mode', provider.isDarkMode, (_) => provider.toggleTheme(), textMain),
            const Divider(height: 1),
            _buildSwitchTile('Push notifications', provider.pushNotifications, provider.togglePushNotifications, textMain),
            const Divider(height: 1),
            _buildSwitchTile('Anomaly alerts', provider.anomalyAlerts, provider.toggleAnomalyAlerts, textMain),
            const Divider(height: 1),
            _buildInfoTile('Currency', '₹ INR', textMain, textMuted),
            const Divider(height: 1),
            _buildInfoTile('Units', 'kW', textMain, textMuted),
            const SizedBox(height: 20),

            // 3. ELECTRICAL SAFETY
            _buildSectionHeader('ELECTRICAL SAFETY', textMuted),
            const SizedBox(height: 10),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Advanced electrical thresholds',
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMain),
              ),
              subtitle: Text(
                'Voltage, frequency, power factor, harmonics alerts',
                style: GoogleFonts.nunito(fontSize: 10.5, color: textMuted),
              ),
              trailing: Icon(Icons.arrow_forward_ios, size: 14, color: textMuted),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdvancedElectricalScreen()),
                );
              },
            ),
            const SizedBox(height: 20),

            // 4. EB TARIFF SLAB
            _buildSectionHeader('EB TARIFF SLAB', textMuted),
            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current slab', style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMain)),
                    Text('Based on this month\'s units so far', style: GoogleFonts.nunito(fontSize: 10.5, color: textMuted)),
                  ],
                ),
                Text(
                  'Slab 2 · ₹6/unit',
                  style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF2DE2B0)),
                ),
              ],
            ),
            const Divider(height: 20),
            _buildInfoTile('Slab range', '101–200 units', textMain, textMuted),
            const Divider(height: 20),
            _buildInfoTile('Units used this cycle', '128 units', textMain, textMuted),
            const SizedBox(height: 24),

            // 5. ACCOUNT LOG OUT
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFFF6B6B)),
                label: Text(
                  'Log Out (${provider.userName})',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFF6B6B),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFF6B6B), width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: () async {
                  await provider.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(ConnectionStatus status) {
    Color pillColor;
    String statusText;

    switch (status) {
      case ConnectionStatus.connected:
        pillColor = const Color(0xFF4ADE80);
        statusText = 'Connected';
        break;
      case ConnectionStatus.connecting:
      case ConnectionStatus.reconnecting:
        pillColor = const Color(0xFFFFC857);
        statusText = 'Connecting';
        break;
      case ConnectionStatus.simulating:
        pillColor = const Color(0xFF2DE2B0);
        statusText = 'Simulating';
        break;
      case ConnectionStatus.error:
        pillColor = const Color(0xFFFF6B6B);
        statusText = 'Error';
        break;
      case ConnectionStatus.disconnected:
        pillColor = const Color(0xFF9EA1A8);
        statusText = 'Disconnected';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: pillColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pillColor,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            statusText,
            style: GoogleFonts.nunito(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: pillColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    Color cardBg,
    Color cardBorder,
    Color textMain,
    Color textMuted, {
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 10.5, fontWeight: FontWeight.w600, color: textMuted),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          style: GoogleFonts.nunito(fontSize: 14, color: textMain),
          decoration: InputDecoration(
            filled: true,
            fillColor: cardBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF2DE2B0)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color textMuted) {
    return Text(
      title,
      style: GoogleFonts.nunito(
        fontSize: 10.5,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.0,
        color: textMuted,
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, ValueChanged<bool> onChanged, Color textMain) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w500, color: textMain),
          ),
          Switch(
            value: value,
            activeTrackColor: const Color(0xFF2DE2B0),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(String title, String value, Color textMain, Color textMuted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w500, color: textMain),
          ),
          Text(
            value,
            style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMuted),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, PowerAnalyzerProvider provider) {
    final nameCtrl = TextEditingController(text: provider.userName);
    final emailCtrl = TextEditingController(text: provider.userEmail);
    final isDark = provider.isDarkMode;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1C2030) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Edit User Profile',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1C2030),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update your display name and email address.',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Username',
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : const Color(0xFF3E3F42),
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: nameCtrl,
              style: GoogleFonts.nunito(
                color: isDark ? Colors.white : const Color(0xFF1C2030),
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Enter your name',
                filled: true,
                fillColor: isDark ? const Color(0xFF1C2030) : const Color(0xFFECEEF2),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Email Address',
              style: GoogleFonts.nunito(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : const Color(0xFF3E3F42),
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.nunito(
                color: isDark ? Colors.white : const Color(0xFF1C2030),
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Enter your email',
                filled: true,
                fillColor: isDark ? const Color(0xFF1C2030) : const Color(0xFFECEEF2),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('Cancel', style: GoogleFonts.nunito(color: const Color(0xFF9EA1A8))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2DE2B0),
              foregroundColor: const Color(0xFF1C2030),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              final newName = nameCtrl.text.trim();
              final newEmail = emailCtrl.text.trim();
              if (newName.isNotEmpty) {
                provider.setUserProfile(newName, newEmail);
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Profile updated for "$newName"!')),
                );
              }
            },
            child: Text('Save', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

