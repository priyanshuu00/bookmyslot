import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/organization_model.dart';
import '../providers/organization_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';

/// Creates a business profile or edits the signed-in admin's profile.
class RegisterBusinessScreen extends StatefulWidget {
  const RegisterBusinessScreen({
    super.key,
    this.existing,
    this.isOnboarding = false,
  });

  /// When set, the screen edits this organization instead of creating one.
  final OrganizationModel? existing;

  /// Shown after organization sign-up; creates the profile as a new admin.
  final bool isOnboarding;

  @override
  State<RegisterBusinessScreen> createState() => _RegisterBusinessScreenState();
}

class _RegisterBusinessScreenState extends State<RegisterBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();
  OrganizationCategory? _category;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) return;
    _nameController.text = existing.name;
    _cityController.text = existing.city;
    _addressController.text = existing.address ?? '';
    _phoneController.text = existing.phone ?? '';
    _descriptionController.text = existing.description ?? '';
    _category = existing.category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final category = _category;
    if (category == null) return;
    FocusScope.of(context).unfocus();
    final provider = context.read<OrganizationProvider>();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final OrganizationModel saved;
      if (widget.existing == null) {
        saved = await provider.createOrganization(
          name: _nameController.text,
          category: category.apiValue,
          description: _descriptionController.text,
          city: _cityController.text,
          address: _addressController.text,
          phone: _phoneController.text,
        );
      } else {
        saved = await provider.updateMyOrganization(
          name: _nameController.text,
          category: category.apiValue,
          description: _descriptionController.text,
          city: _cityController.text,
          address: _addressController.text,
          phone: _phoneController.text,
        );
      }
      if (!mounted) return;
      HapticFeedback.lightImpact();
      if (widget.isOnboarding) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        Navigator.of(context).pop(saved);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.existing != null;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isEditing ? 'Edit Business Profile' : 'List Your Business',
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Icon(
                              Icons.storefront_outlined,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isEditing
                                      ? 'Update your business profile'
                                      : widget.isOnboarding
                                      ? 'Set up your organization to start managing slots'
                                      : 'Create your business profile',
                                  style: textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isEditing
                                      ? 'Keep customers informed about your business details.'
                                      : widget.isOnboarding
                                      ? 'Add your business details so customers can discover and book your slots.'
                                      : 'Tell customers who you are so they can discover and book your slots.',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (_error != null) ...[
                        ErrorBanner(message: _error!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextFormField(
                        controller: _nameController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Business name',
                          hintText: 'e.g. City Care Clinic',
                          prefixIcon: Icon(Icons.storefront_outlined),
                        ),
                        validator: (value) {
                          final name = value?.trim() ?? '';
                          if (name.isEmpty) return 'Business name is required';
                          if (name.length < 2) {
                            return 'Business name must be at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<OrganizationCategory>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        hint: const Text('Select a category'),
                        items: [
                          for (final category in OrganizationCategory.values)
                            DropdownMenuItem(
                              value: category,
                              child: Text(category.apiValue),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _category = value),
                        validator: (value) =>
                            value == null ? 'Select a category' : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _cityController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'City',
                          hintText: 'e.g. Mumbai',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'City is required'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _addressController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          hintText: 'Street and area',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'Address is required'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _phoneController,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone (optional)',
                          hintText: '+91 98765 43210',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 3,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Description (optional)',
                          hintText: 'Tell customers what you offer',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: FilledButton(
                              onPressed: _saving ? null : _submit,
                              child: _saving
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: scheme.onPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        const Flexible(
                                          child: Text(
                                            'Saving…',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      isEditing
                                          ? 'Save changes'
                                          : 'Create business',
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
