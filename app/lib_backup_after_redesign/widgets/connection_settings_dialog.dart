import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/power_analyzer_provider.dart';
import '../services/mqtt_service.dart';
import '../theme/app_theme.dart';

class ConnectionSettingsDialog extends StatefulWidget {
  const ConnectionSettingsDialog({super.key});

  @override
  State<ConnectionSettingsDialog> createState() => _ConnectionSettingsDialogState();
}

class _ConnectionSettingsDialogState extends State<ConnectionSettingsDialog> {
  late final TextEditingController _brokerController;
  late final TextEditingController _portController;
  late final TextEditingController _topicController;
  late final TextEditingController _clientIdController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<PowerAnalyzerProvider>();
    final config = provider.config;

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

  void _applyAndConnect(PowerAnalyzerProvider provider) {
    final port = int.tryParse(_portController.text.trim()) ?? 1883;
    final config = MqttConfig(
      broker: _brokerController.text.trim(),
      port: port,
      topic: _topicController.text.trim(),
      clientId: _clientIdController.text.trim(),
    );

    provider.connect(config);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

    final dialogBg = isDark ? AppTheme.darkCardBg : Colors.white;
    final textMain = AppTheme.getTextMain(isDark);
    final textMuted = AppTheme.getTextMuted(isDark);
    final cardBorder = AppTheme.getBorder(isDark);
    final primaryAccent = isDark ? AppTheme.scopeCurrentColor : const Color(0xFF5F9FC9);

    return Dialog(
      backgroundColor: dialogBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cardBorder, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: primaryAccent.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.settings_ethernet, size: 18, color: primaryAccent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "MQTT & STREAM CONFIGURATION",
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                              color: textMain,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: textMuted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Simulator Mode Section
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2E34) : const Color(0xFFF3F3F3),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? AppTheme.ch1Current.withAlpha(80) : const Color(0xFFE9E9E9),
                  ),
                  boxShadow: AppTheme.neuRaised,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.smart_toy_outlined, size: 17, color: primaryAccent),
                            const SizedBox(width: 6),
                            Text(
                              "BUILT-IN TEST SIMULATOR",
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: primaryAccent,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: provider.connectionStatus == ConnectionStatus.simulating
                                ? AppTheme.statusYellow
                                : primaryAccent,
                            foregroundColor: isDark ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            textStyle: GoogleFonts.robotoMono(fontSize: 10.5, fontWeight: FontWeight.bold),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: Icon(
                            provider.connectionStatus == ConnectionStatus.simulating ? Icons.refresh : Icons.play_arrow,
                            size: 13,
                          ),
                          label: Text(
                            provider.connectionStatus == ConnectionStatus.simulating
                                ? "SIMULATING ACTIVE"
                                : "LAUNCH SIMULATOR",
                          ),
                          onPressed: () {
                            provider.startSimulation(provider.simulationScenario);
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Simulation Load Scenario:",
                      style: GoogleFonts.robotoMono(fontSize: 11, color: textMuted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _buildScenarioChip(provider, SimulationScenario.dynamicFluctuating, "Dynamic Mixed", isDark, primaryAccent),
                        _buildScenarioChip(provider, SimulationScenario.smpsNonLinear, "Non-linear SMPS (High THD)", isDark, primaryAccent),
                        _buildScenarioChip(provider, SimulationScenario.inductiveMotor, "Inductive Motor (Lagging)", isDark, primaryAccent),
                        _buildScenarioChip(provider, SimulationScenario.standardLinear, "Linear Pure Sine", isDark, primaryAccent),
                        _buildScenarioChip(provider, SimulationScenario.capacitiveFilter, "Capacitive (Leading)", isDark, primaryAccent),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Live Broker Settings Form
              Text(
                "LIVE BROKER SETTINGS",
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 8),

              // Quick presets
              Row(
                children: [
                  _buildPresetButton("Live Rig (98.130..)", "98.130.58.226", 1883, isDark),
                  const SizedBox(width: 6),
                  _buildPresetButton("Localhost", "127.0.0.1", 1883, isDark),
                  const SizedBox(width: 6),
                  _buildPresetButton("Public EMQX", "broker.emqx.io", 1883, isDark),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      controller: _brokerController,
                      label: "Broker Host / IP",
                      hint: "e.g. 98.130.58.226",
                      isDark: isDark,
                      primaryAccent: primaryAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: _buildTextField(
                      controller: _portController,
                      label: "Port",
                      hint: "1883",
                      isNumber: true,
                      isDark: isDark,
                      primaryAccent: primaryAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              _buildTextField(
                controller: _topicController,
                label: "MQTT Topic",
                hint: "power/meter/meter_3ph/data",
                isDark: isDark,
                primaryAccent: primaryAccent,
              ),
              const SizedBox(height: 16),

              // Footer Buttons
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      "CANCEL",
                      style: GoogleFonts.robotoMono(fontSize: 11.5, color: textMuted),
                    ),
                  ),
                  if (provider.connectionStatus == ConnectionStatus.connected)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.statusRed),
                        foregroundColor: AppTheme.statusRed,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        provider.disconnect();
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        "DISCONNECT",
                        style: GoogleFonts.robotoMono(fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryAccent,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    icon: const Icon(Icons.link, size: 15),
                    label: Text(
                      "CONNECT TO BROKER",
                      style: GoogleFonts.robotoMono(fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _applyAndConnect(provider),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScenarioChip(PowerAnalyzerProvider provider, SimulationScenario scenario, String label, bool isDark, Color accent) {
    final isSelected = provider.simulationScenario == scenario;
    final surfaceLight = isDark ? AppTheme.surfaceLight : const Color(0xFFF2F2F2);

    return InkWell(
      onTap: () => provider.setSimulationScenario(scenario),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? accent.withAlpha(40) : surfaceLight,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? accent : AppTheme.getBorder(isDark),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.robotoMono(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? accent : AppTheme.getTextMuted(isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetButton(String label, String host, int port, bool isDark) {
    final surfaceLight = isDark ? AppTheme.surfaceLight : const Color(0xFFECEEF2);

    return Expanded(
      child: InkWell(
        onTap: () {
          _brokerController.text = host;
          _portController.text = port.toString();
        },
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: surfaceLight,
            borderRadius: BorderRadius.circular(4),
            boxShadow: AppTheme.neuRaisedSm,
          ),
          child: Text(
            label,
            style: GoogleFonts.robotoMono(fontSize: 9.5, color: AppTheme.getTextMuted(isDark)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool isDark,
    required Color primaryAccent,
    bool isNumber = false,
    bool isPassword = false,
  }) {
    final textMain = AppTheme.getTextMain(isDark);
    final textMuted = AppTheme.getTextMuted(isDark);
    final textDim = AppTheme.getTextDim(isDark);
    final cardBorder = AppTheme.getBorder(isDark);
    final surfaceLight = isDark ? AppTheme.surfaceLight : const Color(0xFFECEEF2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.robotoMono(fontSize: 10.5, color: textMuted),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          obscureText: isPassword,
          style: GoogleFonts.robotoMono(fontSize: 11.5, color: textMain),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: GoogleFonts.robotoMono(fontSize: 11.5, color: textDim),
            filled: true,
            fillColor: surfaceLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: primaryAccent),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          ),
        ),
      ],
    );
  }
}
