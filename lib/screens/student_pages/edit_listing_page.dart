import 'package:flutter/material.dart';
import 'package:im_mart_new/models/category_model.dart';
import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:im_mart_new/services/product_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class EditListingPage extends StatefulWidget {
  const EditListingPage({super.key, required this.product});

  final MarketplaceProduct product;

  @override
  State<EditListingPage> createState() => _EditListingPageState();
}

class _EditListingPageState extends State<EditListingPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _locationController;
  late final TextEditingController _sellerNameController;

  List<CategoryModel> _categories = const [];
  int? _categoryId;
  late String _condition;
  late String _pickupMethod;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _titleController = TextEditingController(text: product.title);
    _descriptionController = TextEditingController(text: product.description);
    _priceController = TextEditingController(text: product.price.toString());
    _quantityController = TextEditingController(text: product.quantity.toString());
    _locationController = TextEditingController(text: product.meetingLocation ?? '');
    _sellerNameController = TextEditingController(text: product.sellerDisplayName);
    _categoryId = product.categoryId;
    _condition = product.condition;
    _pickupMethod = product.pickupMethod;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _service.getCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (error) {
      if (mounted) _showMessage('Could not load categories: $error', true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryId == null) {
      _showMessage('Select a category.', true);
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.updateProduct(
        productId: widget.product.id,
        categoryId: _categoryId!,
        sellerDisplayName: _sellerNameController.text,
        title: _titleController.text,
        description: _descriptionController.text,
        price: double.parse(_priceController.text.trim()),
        quantity: int.parse(_quantityController.text.trim()),
        condition: _condition,
        meetingLocation: _locationController.text,
        pickupMethod: _pickupMethod,
      );
      if (!mounted) return;
      _showMessage('Listing updated.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _showMessage('Could not update listing: $error', true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message, [bool error = false]) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _locationController.dispose();
    _sellerNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Listing')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: widget.product.marketplaceType,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Marketplace',
                        prefixIcon: Icon(Icons.storefront),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _sellerNameController,
                      decoration: InputDecoration(
                        labelText: widget.product.marketplaceType == 'CSR'
                            ? 'Seller Class'
                            : 'Seller Name',
                        prefixIcon: const Icon(Icons.person),
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: _categories.any((item) => item.id == _categoryId)
                          ? _categoryId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: _categories
                          .map((item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(item.name),
                              ))
                          .toList(),
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        alignLabelWithHint: true,
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Price (RM)'),
                            validator: (value) => double.tryParse(value ?? '') == null
                                ? 'Invalid price'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _quantityController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Quantity'),
                            validator: (value) {
                              final quantity = int.tryParse(value ?? '');
                              return quantity == null || quantity < 1
                                  ? 'Invalid quantity'
                                  : null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: const ['New', 'Like New', 'Good', 'Fair', 'Service']
                          .contains(_condition)
                          ? _condition
                          : null,
                      decoration: const InputDecoration(labelText: 'Condition'),
                      items: const ['New', 'Like New', 'Good', 'Fair', 'Service']
                          .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _condition = value ?? _condition),
                      validator: (value) =>
                      value == null ? 'Please select a condition.' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: const ['Self Pickup', 'Meet-up', 'Delivery', 'Online']
                          .contains(_pickupMethod)
                          ? _pickupMethod
                          : null,
                      decoration: const InputDecoration(labelText: 'Pickup Method'),
                      items: const ['Self Pickup', 'Meet-up', 'Delivery', 'Online']
                          .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _pickupMethod = value ?? _pickupMethod),
                      validator: (value) =>
                      value == null ? 'Please select a pickup method.' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Meeting Location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save),
                        label: const Text('Save Changes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondarySageGreen,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'This field is required.'
      : null;
}
