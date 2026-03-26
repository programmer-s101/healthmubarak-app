import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:uuid/uuid.dart';

import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/item_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/features/admin/items/providers/admin_items_provider.dart';

class AddEditItemPage extends ConsumerStatefulWidget {
  final String? itemId; // if null -> Add mode
  const AddEditItemPage({super.key, this.itemId});

  @override
  ConsumerState<AddEditItemPage> createState() => _AddEditItemPageState();
}

class _AddEditItemPageState extends ConsumerState<AddEditItemPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _basePriceCtrl = TextEditingController();
  final _baseQtyCtrl = TextEditingController(text: '1.0');
  final _minQtyCtrl = TextEditingController(text: '0.1');
  final _maxQtyCtrl = TextEditingController(text: '10.0');
  final _stepSizeCtrl = TextEditingController(text: '0.1');

  String _selectedUnit = 'Kg';
  bool _isQtyEditable = true;
  bool _isVisible = true;

  File? _selectedImage;
  String? _existingImageUrl;
  bool _isLoading = false;

  final _units = ['Kg', 'L', 'Piece', 'Tray', 'Gm'];

  @override
  void initState() {
    super.initState();
    if (widget.itemId != null) {
      _loadExistingItem();
    }
  }

  Future<void> _loadExistingItem() async {
    setState(() => _isLoading = true);
    final item = await ref.read(adminSingleItemProvider(widget.itemId!).future);
    if (!mounted) return;
    if (item != null) {
      _nameCtrl.text = item.name;
      _descCtrl.text = item.description;
      _basePriceCtrl.text = item.basePrice.toString();
      _baseQtyCtrl.text = item.baseQuantity.toString();
      _minQtyCtrl.text = item.minQuantity.toString();
      _maxQtyCtrl.text = item.maxQuantity.toString();
      _stepSizeCtrl.text = item.stepSize.toString();

      setState(() {
        _selectedUnit = item.unit;
        _isQtyEditable = item.isQuantityEditable;
        _isVisible = item.isVisible;
        _existingImageUrl = item.imageUrl;
      });
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _basePriceCtrl.dispose();
    _baseQtyCtrl.dispose();
    _minQtyCtrl.dispose();
    _maxQtyCtrl.dispose();
    _stepSizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (file != null) {
      setState(() {
        _selectedImage = File(file.path);
      });
    }
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate image if new item
    if (widget.itemId == null && _selectedImage == null) {
      showErrorSnack(context, 'Please upload an item image');
      return;
    }

    final ok = await showConfirmDialog(
      context,
      title: widget.itemId == null ? 'Add Item' : 'Update Item',
      message: 'Are you sure you want to save these details?',
    );
    if (!ok || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final fb = ref.read(firebaseServiceProvider);
      final id = widget.itemId ?? const Uuid().v4();
      String imageUrl = _existingImageUrl ?? '';

      if (_selectedImage != null) {
        imageUrl = await fb.uploadItemImage(_selectedImage!, id);
      }

      final item = ItemModel(
        id: id,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        imageUrl: imageUrl,
        unit: _selectedUnit,
        basePrice: double.parse(_basePriceCtrl.text),
        baseQuantity: double.parse(_baseQtyCtrl.text),
        isQuantityEditable: _isQtyEditable,
        minQuantity: double.parse(_minQtyCtrl.text),
        maxQuantity: double.parse(_maxQtyCtrl.text),
        stepSize: double.parse(_stepSizeCtrl.text),
        isVisible: _isVisible,
        createdAt: widget.itemId == null
            ? DateTime.now()
            : null, // keep original on edit
      );

      if (widget.itemId == null) {
        await fb.db
            .collection(AppConstants.colItems)
            .doc(id)
            .set(item.toFirestore());
        // NOTE: FCM notification triggered by Cloud Function on new item creation.
      } else {
        await fb.db
            .collection(AppConstants.colItems)
            .doc(id)
            .update(item.toFirestore());
      }

      if (!mounted) return;
      showSuccessSnack(context, 'Item saved successfully');
      context.pop();
    } catch (e) {
      if (mounted) showErrorSnack(context, 'Error saving item: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.itemId == null ? 'Add New Item' : 'Edit Item';

    return LoadingOverlay(
      isLoading: _isLoading,
      message: 'Saving Item...',
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          backgroundColor: AppColors.primary,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Image Picker ──
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border, width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: _selectedImage != null
                            ? Image.file(_selectedImage!, fit: BoxFit.cover)
                            : _existingImageUrl != null &&
                                    _existingImageUrl!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _existingImageUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_photo_alternate_rounded,
                                          size: 36, color: AppColors.textHint),
                                      SizedBox(height: 8),
                                      Text('Add Image',
                                          style: TextStyle(
                                              color: AppColors.textHint,
                                              fontSize: 12)),
                                    ],
                                  ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // ── Basic Info ──
                const Text('Basic Details', style: AppTextStyles.headlineSmall),
                const SizedBox(height: 16),

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Item Name',
                  hint: 'e.g. Moringa',
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                AppTextField(
                  controller: _descCtrl,
                  label: 'Description',
                  hint: 'e.g. For managing weight',
                  maxLines: 2,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 32),

                // ── Pricing & Unit ──
                const Text('Pricing & Unit Settings',
                    style: AppTextStyles.headlineSmall),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _basePriceCtrl,
                        label: 'Base Price (₹)',
                        hint: '400',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,2}'))
                        ],
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedUnit,
                        decoration: InputDecoration(
                          labelText: 'Measurement Unit',
                          filled: true,
                          fillColor: AppColors.surfaceVariant,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                        items: _units
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedUnit = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                AppTextField(
                  controller: _baseQtyCtrl,
                  label: 'Base Quantity',
                  hint: '1.0',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
                  ],
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pricing logic: (Qty / Base Qty) × Base Price. This keeps pricing dynamic based on user selection.',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.primaryDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // ── Quantity Rules ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('User Quantity Adjustment',
                        style: AppTextStyles.headlineSmall),
                    Switch(
                      value: _isQtyEditable,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setState(() => _isQtyEditable = v),
                    ),
                  ],
                ),
                Text(
                  'If OFF, users can only purchase exactly the base quantity.',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),

                if (_isQtyEditable) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _minQtyCtrl,
                          label: 'Min Qty',
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d{0,2}'))
                          ],
                          validator: (v) => v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          controller: _maxQtyCtrl,
                          label: 'Max Qty',
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d{0,2}'))
                          ],
                          validator: (v) => v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          controller: _stepSizeCtrl,
                          label: 'Step Size',
                          hint: '0.1 or 1',
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d{0,2}'))
                          ],
                          validator: (v) => v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Step size controls the + / - stepper buttons (e.g. 0.1, 0.5, 1.0)',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textHint),
                  ),
                  const SizedBox(height: 32),
                ],

                // ── Visible Toggle ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Visible to Users',
                        style: AppTextStyles.headlineSmall),
                    Switch(
                      value: _isVisible,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setState(() => _isVisible = v),
                    ),
                  ],
                ),
                const SizedBox(height: 48),

                // ── Save ──
                AppButton(
                  label: 'Save Item',
                  icon: Icons.save_rounded,
                  onPressed: _saveItem,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
