import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/device_load_breakdown.dart';
import '../providers/power_analyzer_provider.dart';

class AddDeviceDialog extends StatefulWidget {
  const AddDeviceDialog({super.key});

  @override
  State<AddDeviceDialog> createState() => _AddDeviceDialogState();
}

class _AddDeviceDialogState extends State<AddDeviceDialog> {
  final TextEditingController _nameController = TextEditingController(text: 'Smart AC');
  final TextEditingController _powerController = TextEditingController(text: '1.2');

  int _selectedCategoryIndex = 0;
  String _selectedRoom = 'Living Room';
  String _selectedPhase = 'R-Phase';
  bool _isDeviceOn = true;
  String? _nameError;

  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Air Conditioner',
      'iconName': 'snowflake',
      'icon': Icons.ac_unit_rounded,
      'color': const Color(0xFF6CCBAE),
      'defaultKw': 1.2,
    },
    {
      'name': 'Water Heater',
      'iconName': 'water_drop',
      'icon': Icons.water_drop_outlined,
      'color': const Color(0xFFEC9A64),
      'defaultKw': 0.8,
    },
    {
      'name': 'EV Charger',
      'iconName': 'electric_car',
      'icon': Icons.electric_car_rounded,
      'color': const Color(0xFF6E9EEB),
      'defaultKw': 3.6,
    },
    {
      'name': 'Refrigerator',
      'iconName': 'refrigerator',
      'icon': Icons.kitchen_outlined,
      'color': const Color(0xFF7FA9EE),
      'defaultKw': 0.25,
    },
    {
      'name': 'Washing Machine',
      'iconName': 'local_laundry_service',
      'icon': Icons.local_laundry_service_outlined,
      'color': const Color(0xFFAE9EEB),
      'defaultKw': 0.5,
    },
    {
      'name': 'Smart Lighting',
      'iconName': 'lightbulb',
      'icon': Icons.lightbulb_outline_rounded,
      'color': const Color(0xFFF0C766),
      'defaultKw': 0.08,
    },
    {
      'name': 'PC & Workstation',
      'iconName': 'laptop',
      'icon': Icons.laptop_mac_rounded,
      'color': const Color(0xFF6BC596),
      'defaultKw': 0.35,
    },
    {
      'name': 'Ceiling Fan',
      'iconName': 'mode_fan',
      'icon': Icons.mode_fan_off_outlined,
      'color': const Color(0xFFE79AC4),
      'defaultKw': 0.07,
    },
    {
      'name': 'Smart Plug / Other',
      'iconName': 'router',
      'icon': Icons.power_outlined,
      'color': const Color(0xFF9EA1A8),
      'defaultKw': 0.15,
    },
  ];

  final List<String> _rooms = [
    'Living Room',
    'Master Bedroom',
    'Kitchen',
    'Garage',
    'Office',
    'Balcony',
    'Dining Room',
  ];

  final List<String> _phases = ['R-Phase', 'Y-Phase', 'B-Phase'];

  @override
  void dispose() {
    _nameController.dispose();
    _powerController.dispose();
    super.dispose();
  }

  void _onCategorySelected(int index) {
    setState(() {
      _selectedCategoryIndex = index;
      _nameController.text = _categories[index]['name'] as String;
      _powerController.text = (_categories[index]['defaultKw'] as double).toString();
      _nameError = null;
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter a device name');
      return;
    }

    final double power = double.tryParse(_powerController.text.trim()) ?? 0.5;
    final cat = _categories[_selectedCategoryIndex];

    final newAppliance = TrackedAppliance(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: '$name ($_selectedRoom)',
      iconName: cat['iconName'] as String,
      themeColor: cat['color'] as Color,
      baseKw: power,
      isLarge: power >= 1.0,
      runtimeStatus: _isDeviceOn ? 'Online · $_selectedPhase' : 'Turned Off',
      isOn: _isDeviceOn,
      sparkline: [
        power * 0.4,
        power * 0.6,
        power * 0.7,
        power * 0.85,
        power * 0.9,
        power * 0.95,
        power,
      ],
    );

    context.read<PowerAnalyzerProvider>().addAppliance(newAppliance);
    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(cat['icon'] as IconData, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text('Added "$name" to your Device Loads!'),
          ],
        ),
        backgroundColor: const Color(0xFF5FB98C),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PowerAnalyzerProvider>();
    final isDark = provider.isDarkMode;

    final dialogBg = isDark ? const Color(0xFF2A2E34) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF33383F) : const Color(0xFFEDEDED);
    final textMain = isDark ? Colors.white : const Color(0xFF2A2E34);
    final textMuted = isDark ? const Color(0xFF9EA1A8) : const Color(0xFF707277);
    final inputBg = isDark ? const Color(0xFF2A2E34) : const Color(0xFFECEEF2);
    final accentGold = const Color(0xFFEEC074);
    final selectedCat = _categories[_selectedCategoryIndex];

    return Dialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cardBorder, width: 1.2),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (selectedCat['color'] as Color).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: (selectedCat['color'] as Color).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Icon(
                      selectedCat['icon'] as IconData,
                      color: selectedCat['color'] as Color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Smart Device',
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: textMain,
                          ),
                        ),
                        Text(
                          'Track power consumption & load breakdown',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: textMuted, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. Select Device Type / Category
              Text(
                'DEVICE CATEGORY',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = index == _selectedCategoryIndex;
                    final Color color = cat['color'] as Color;

                    return GestureDetector(
                      onTap: () => _onCategorySelected(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 76,
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: isDark ? 0.22 : 0.15)
                              : inputBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected ? color : cardBorder,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              cat['icon'] as IconData,
                              size: 22,
                              color: isSelected ? color : textMuted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cat['name'] as String,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 10,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? textMain : textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // 3. Device Name Input
              Text(
                'DEVICE NAME',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMain),
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
                decoration: InputDecoration(
                  hintText: 'e.g. Master Bed AC, Kitchen Fridge',
                  hintStyle: GoogleFonts.nunito(fontSize: 13, color: textMuted.withValues(alpha: 0.6)),
                  errorText: _nameError,
                  filled: true,
                  fillColor: inputBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: selectedCat['color'] as Color, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Room & Phase Row
              Row(
                children: [
                  // Room Dropdown
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LOCATION / ROOM',
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: inputBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: cardBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedRoom,
                              isExpanded: true,
                              dropdownColor: dialogBg,
                              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: textMain),
                              items: _rooms.map((room) {
                                return DropdownMenuItem(value: room, child: Text(room));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedRoom = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Phase Circuit Dropdown
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PHASE',
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: inputBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: cardBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedPhase,
                              isExpanded: true,
                              dropdownColor: dialogBg,
                              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: textMain),
                              items: _phases.map((phase) {
                                return DropdownMenuItem(value: phase, child: Text(phase));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedPhase = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 5. Rated Power in kW
              Text(
                'RATED POWER DRAW (kW)',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _powerController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: textMain),
                      decoration: InputDecoration(
                        hintText: 'e.g. 1.2',
                        suffixText: 'kW',
                        suffixStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold, color: textMuted),
                        filled: true,
                        fillColor: inputBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: cardBorder),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Quick presets
                  Wrap(
                    spacing: 4,
                    children: [0.5, 1.2, 2.0].map((kw) {
                      return ActionChip(
                        label: Text('${kw}kW', style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.bold)),
                        backgroundColor: inputBg,
                        side: BorderSide(color: cardBorder),
                        padding: EdgeInsets.zero,
                        onPressed: () => setState(() => _powerController.text = kw.toString()),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 6. Device Initial Power State Switch
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: inputBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cardBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isDeviceOn ? Icons.power_rounded : Icons.power_off_rounded,
                          color: _isDeviceOn ? const Color(0xFF6BC596) : const Color(0xFFE57373),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Device Initial State',
                              style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: textMain),
                            ),
                            Text(
                              _isDeviceOn ? 'Device starts ON & active' : 'Device starts OFF (Standby)',
                              style: GoogleFonts.nunito(fontSize: 11, color: textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Switch(
                      value: _isDeviceOn,
                      activeTrackColor: const Color(0xFF6BC596),
                      onChanged: (val) => setState(() => _isDeviceOn = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 7. Action Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentGold,
                    foregroundColor: const Color(0xFF2A2E34),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _submit,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_circle_outline_rounded, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Add Device to Dashboard',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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
