import 'package:flutter/material.dart';
import 'package:rozgar_connect/services/user_service.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/utils/skills_list.dart';

class EditLabourerProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditLabourerProfileScreen({
    super.key,
    required this.user,
  });

  @override
  State<EditLabourerProfileScreen> createState() =>
      _EditLabourerProfileScreenState();
}

class _EditLabourerProfileScreenState
    extends State<EditLabourerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _userService = UserService();

  Set<String> _selectedSkills = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill with existing data
    _firstNameController.text = widget.user.firstName;
    _lastNameController.text = widget.user.lastName;
    _phoneController.text = widget.user.phoneNumber.replaceFirst('+92', '0');
    _locationController.text = widget.user.location ?? '';
    _selectedSkills = Set.from(widget.user.skills ?? []);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  bool _hasChanges() {
    String currentPhone = _formatPhoneNumber(_phoneController.text.trim());

    return _firstNameController.text.trim() != widget.user.firstName ||
        _lastNameController.text.trim() != widget.user.lastName ||
        currentPhone != widget.user.phoneNumber ||
        _locationController.text.trim() != (widget.user.location ?? '') ||
        !_selectedSkills.containsAll(widget.user.skills ?? []) ||
        !(widget.user.skills ?? []).toSet().containsAll(_selectedSkills);
  }

  String _formatPhoneNumber(String phone) {
    String currentPhone = phone;
    if (!currentPhone.startsWith('+')) {
      if (currentPhone.startsWith('0')) {
        currentPhone = currentPhone.substring(1);
      }
      currentPhone = '+92$currentPhone';
    }
    return currentPhone;
  }

  void _showSkillsDialog() async {
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (context) => _SkillsSelectionDialog(
        initialSkills: _selectedSkills,
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedSkills = selected;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSkills.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one skill')),
      );
      return;
    }

    if (!_hasChanges()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No changes to save')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String phoneNumber = _formatPhoneNumber(_phoneController.text.trim());

      final updateData = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'phoneNumber': phoneNumber,
        'location': _locationController.text.trim(),
        'skills': _selectedSkills.toList(),
      };

      await _userService.updateUserProfile(widget.user.uid, updateData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true); // tell caller we updated
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.edit,
                size: 80,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              const Text(
                'Update Your Information',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // First Name
              TextFormField(
                controller: _firstNameController,
                decoration: const InputDecoration(
                  labelText: 'First Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your first name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Last Name
              TextFormField(
                controller: _lastNameController,
                decoration: const InputDecoration(
                  labelText: 'Last Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your last name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Phone Number
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                  hintText: '03XX XXXXXXX',
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your phone number';
                  }
                  String cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
                  if (cleaned.startsWith('0')) {
                    cleaned = cleaned.substring(1);
                  }
                  if (cleaned.length != 10) {
                    return 'Please enter a valid 10-digit phone number';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Location
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your location';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Skills
              InkWell(
                onTap: _showSkillsDialog,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Skills',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.work),
                  ),
                  child: _selectedSkills.isEmpty
                      ? const Text('Tap to select skills')
                      : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedSkills.map((skill) {
                      return Chip(
                        label: Text(skill),
                        onDeleted: () {
                          setState(() {
                            _selectedSkills.remove(skill);
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Single "Save" button (no OTP)
              ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save Changes',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillsSelectionDialog extends StatefulWidget {
  final Set<String> initialSkills;

  const _SkillsSelectionDialog({
    required this.initialSkills,
  });

  @override
  State<_SkillsSelectionDialog> createState() =>
      _SkillsSelectionDialogState();
}

class _SkillsSelectionDialogState extends State<_SkillsSelectionDialog> {
  late Set<String> selectedSkills;

  @override
  void initState() {
    super.initState();
    selectedSkills = Set.from(widget.initialSkills);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Skills'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: SkillsList.availableSkills.length,
          itemBuilder: (context, index) {
            final skill = SkillsList.availableSkills[index];
            return CheckboxListTile(
              title: Text(skill),
              value: selectedSkills.contains(skill),
              onChanged: (bool? value) {
                setState(() {
                  if (value == true) {
                    selectedSkills.add(skill);
                  } else {
                    selectedSkills.remove(skill);
                  }
                });
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, selectedSkills),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
