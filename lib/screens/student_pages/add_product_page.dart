import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:im_mart_new/models/category_model.dart';
import 'package:im_mart_new/services/product_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({
    super.key,
    required this.marketplaceType,
  });

  final String marketplaceType;

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _meetingLocationController = TextEditingController();
  final _sellerDisplayNameController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _productService = ProductService();

  List<CategoryModel> _categories = const [];
  int? _selectedCategoryId;
  String _condition = 'Good';
  String _pickupMethod = 'Meet-up';
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _loadingCategories = true;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _sellerDisplayNameController.text =
        _productService.suggestedSellerName(widget.marketplaceType);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _productService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _loadingCategories = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingCategories = false);
      _showMessage('Could not load categories: $error', isError: true);
    }
  }

  Future<void> _pickImage() async {
    if (_publishing) return;

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not open the image gallery: $error', isError: true);
    }
  }

  Future<void> _publishListing() async {
    FocusScope.of(context).unfocus();

    final formIsValid = _formKey.currentState?.validate() ?? false;
    if (!formIsValid) return;

    if (_selectedCategoryId == null) {
      _showMessage('Please select a category.', isError: true);
      return;
    }

    if (_selectedImage == null || _selectedImageBytes == null) {
      _showMessage('Please add a product image.', isError: true);
      return;
    }

    setState(() => _publishing = true);
    String? createdProductId;

    try {
      createdProductId = await _productService.createProduct(
        categoryId: _selectedCategoryId!,
        marketplaceType: widget.marketplaceType,
        sellerDisplayName: _sellerDisplayNameController.text,
        title: _titleController.text,
        description: _descriptionController.text,
        price: double.parse(_priceController.text.trim()),
        quantity: int.parse(_quantityController.text.trim()),
        condition: _condition,
        meetingLocation: _meetingLocationController.text,
        pickupMethod: _pickupMethod,
      );

      final fileName = _selectedImage!.name;
      final extension = fileName.contains('.')
          ? fileName.split('.').last
          : 'jpg';

      await _productService.uploadProductImage(
        productId: createdProductId,
        bytes: _selectedImageBytes!,
        extension: extension,
      );

      if (!mounted) return;
      _showMessage('Listing published successfully.');
      Navigator.pop(context, true);
    } catch (error) {
      // Keep the database synchronized: if image upload fails after the product
      // row was created, remove that incomplete product row.
      if (createdProductId != null) {
        try {
          await _productService.deleteProduct(createdProductId);
        } catch (_) {
          // The original error is more useful to the user.
        }
      }

      if (!mounted) return;
      _showMessage('Could not publish listing: $error', isError: true);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : null,
        ),
      );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _meetingLocationController.dispose();
    _sellerDisplayNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Sale')),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add New Listing',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.secondarySageGreen,
                  ),
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: _publishing ? null : _pickImage,
                  borderRadius: BorderRadius.circular(15),
                  child: Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: AppTheme.secondarySageGreen.withOpacity(0.3),
                      ),
                    ),
                    child: _selectedImageBytes == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                size: 50,
                                color: AppTheme.secondarySageGreen
                                    .withOpacity(0.6),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap to upload image',
                                style: TextStyle(
                                  color: AppTheme.secondarySageGreen
                                      .withOpacity(0.7),
                                ),
                              ),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.memory(
                                  _selectedImageBytes!,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.edit,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                          SizedBox(width: 5),
                                          Text(
                                            'Change',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  initialValue: widget.marketplaceType,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Marketplace',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _sellerDisplayNameController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: widget.marketplaceType == 'CSR'
                        ? 'Seller Class'
                        : 'Seller Name',
                    hintText: widget.marketplaceType == 'CSR'
                        ? 'Example: DCS 5A'
                        : 'Enter your full name',
                    prefixIcon: Icon(
                      widget.marketplaceType == 'CSR'
                          ? Icons.groups_outlined
                          : Icons.person_outline,
                    ),
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 2) {
                      return widget.marketplaceType == 'CSR'
                          ? 'Enter the class name.'
                          : 'Enter the seller name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    prefixIcon: Icon(Icons.shopping_bag),
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 3) {
                      return 'Enter at least 3 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.description),
                  ),
                  validator: (value) {
                    if ((value?.trim().length ?? 0) < 5) {
                      return 'Enter a clearer description.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Price (RM)',
                          prefixIcon: Icon(Icons.price_change),
                        ),
                        validator: (value) {
                          final price = double.tryParse(value?.trim() ?? '');
                          if (price == null || price < 0) {
                            return 'Invalid price.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (value) {
                          final quantity = int.tryParse(value?.trim() ?? '');
                          if (quantity == null || quantity < 1) {
                            return 'Minimum 1.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  value: _selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category),
                  ),
                  hint: Text(
                    _loadingCategories
                        ? 'Loading categories...'
                        : 'Select Category',
                  ),
                  items: _categories
                      .map(
                        (category) => DropdownMenuItem<int>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      )
                      .toList(),
                  onChanged: _publishing || _loadingCategories
                      ? null
                      : (value) =>
                          setState(() => _selectedCategoryId = value),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: _condition,
                  decoration: const InputDecoration(
                    labelText: 'Condition',
                    prefixIcon: Icon(Icons.verified_outlined),
                  ),
                  items: const ['New', 'Like New', 'Good', 'Fair']
                      .map(
                        (value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: _publishing
                      ? null
                      : (value) => setState(() => _condition = value!),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _meetingLocationController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Meeting Location',
                    hintText: 'Library, cafeteria, Block A lobby...',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: _pickupMethod,
                  decoration: const InputDecoration(
                    labelText: 'Pickup Method',
                    prefixIcon: Icon(Icons.local_shipping_outlined),
                  ),
                  items: const [
                    'Self Pickup',
                    'Meet-up',
                    'Delivery',
                    'Online',
                  ]
                      .map(
                        (value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: _publishing
                      ? null
                      : (value) => setState(() => _pickupMethod = value!),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _publishing ? null : _publishListing,
                    child: _publishing
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Publish Listing'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
