import 'format.dart';

const String kSiteOrigin = 'https://www.adeefoods.com';

String imgUrl(dynamic value) {
  final s = asString(value);
  if (s.isEmpty) return '';
  if (s.startsWith('http://') || s.startsWith('https://')) return s;
  if (s.startsWith('/')) return '$kSiteOrigin$s';
  return '$kSiteOrigin/$s';
}

class Variant {
  final String id;
  final String label;
  final double price;
  final double? comparePrice;
  final int stock;
  final bool inStock;
  final bool isDefault;
  final bool isActive;

  Variant({
    required this.id,
    required this.label,
    required this.price,
    required this.comparePrice,
    required this.stock,
    required this.inStock,
    required this.isDefault,
    required this.isActive,
  });

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
        id: asString(j['id']),
        label: asString(j['label']),
        price: asDouble(j['price']),
        comparePrice: j['comparePrice'] == null ? null : asDouble(j['comparePrice']),
        stock: asInt(j['stock']),
        inStock: j['inStock'] != false,
        isDefault: j['isDefault'] == true,
        isActive: j['isActive'] != false,
      );
}

class Product {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String unit;
  final double price;
  final double? comparePrice;
  final int discountPercent;
  final String image;
  final List<String> gallery;
  final String badge;
  final double rating;
  final int reviewCount;
  final int stock;
  final bool inStock;
  final bool lowStock;
  final int lowStockThreshold;
  final String categoryId;
  final String categoryName;
  final String brandId;
  final String brandName;
  final bool hasVariants;
  final String? defaultVariantId;
  final List<Variant> variants;
  final bool isFeatured;
  final bool isActive;
  final bool isArchived;
  final String sku;

  Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.unit,
    required this.price,
    required this.comparePrice,
    required this.discountPercent,
    required this.image,
    required this.gallery,
    required this.badge,
    required this.rating,
    required this.reviewCount,
    required this.stock,
    required this.inStock,
    required this.lowStock,
    required this.lowStockThreshold,
    required this.categoryId,
    required this.categoryName,
    required this.brandId,
    required this.brandName,
    required this.hasVariants,
    required this.defaultVariantId,
    required this.variants,
    required this.isFeatured,
    required this.isActive,
    required this.isArchived,
    required this.sku,
  });

  factory Product.fromJson(Map<String, dynamic> j) {
    final cat = j['category'] is Map<String, dynamic> ? j['category'] as Map<String, dynamic> : <String, dynamic>{};
    final brand = j['brand'] is Map<String, dynamic> ? j['brand'] as Map<String, dynamic> : <String, dynamic>{};
    return Product(
      id: asString(j['id']),
      name: asString(j['name']),
      slug: asString(j['slug']),
      description: asString(j['description']),
      unit: asString(j['unit']),
      price: asDouble(j['price']),
      comparePrice: j['comparePrice'] == null ? null : asDouble(j['comparePrice']),
      discountPercent: asInt(j['discountPercent']),
      image: imgUrl(j['image']),
      gallery: (j['gallery'] is List) ? (j['gallery'] as List).map((e) => imgUrl(e)).where((e) => e.isNotEmpty).toList() : <String>[],
      badge: asString(j['badge'], 'NONE'),
      rating: asDouble(j['rating']),
      reviewCount: asInt(j['reviewCount']),
      stock: asInt(j['stock']),
      inStock: j['inStock'] != false,
      lowStock: j['lowStock'] == true,
      lowStockThreshold: asInt(j['lowStockThreshold'], 10),
      categoryId: asString(cat['id']),
      categoryName: asString(cat['name']),
      brandId: asString(brand['id']),
      brandName: asString(brand['name']),
      hasVariants: j['hasVariants'] == true,
      defaultVariantId: j['defaultVariantId']?.toString(),
      variants: asMapList(j['variants']).map(Variant.fromJson).toList(),
      isFeatured: j['isFeatured'] == true,
      isActive: j['isActive'] != false,
      isArchived: j['isArchived'] == true,
      sku: asString(j['sku']),
    );
  }

  bool get onSale => comparePrice != null && comparePrice! > price;
}

class Category {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String image;
  final String? parentId;
  final int productCount;
  final bool isActive;
  final int sortOrder;

  Category({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.image,
    required this.parentId,
    required this.productCount,
    required this.isActive,
    required this.sortOrder,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: asString(j['id']),
        name: asString(j['name']),
        slug: asString(j['slug']),
        description: asString(j['description']),
        image: imgUrl(j['image']),
        parentId: j['parentId']?.toString(),
        productCount: asInt(j['productCount']),
        isActive: j['isActive'] != false,
        sortOrder: asInt(j['sortOrder']),
      );
}

class CartItem {
  final String id;
  final String productId;
  final String? variantId;
  final String? variantLabel;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final int maxQuantity;
  final String? issue;
  final Product product;

  CartItem({
    required this.id,
    required this.productId,
    required this.variantId,
    required this.variantLabel,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.maxQuantity,
    required this.issue,
    required this.product,
  });

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        id: asString(j['id']),
        productId: asString(j['productId']),
        variantId: j['variantId']?.toString(),
        variantLabel: j['variantLabel']?.toString(),
        quantity: asInt(j['quantity'], 1),
        unitPrice: asDouble(j['unitPrice']),
        lineTotal: asDouble(j['lineTotal']),
        maxQuantity: asInt(j['maxQuantity'], 99),
        issue: j['issue']?.toString(),
        product: Product.fromJson(j['product'] is Map<String, dynamic> ? j['product'] as Map<String, dynamic> : <String, dynamic>{}),
      );
}

class CartData {
  final List<CartItem> items;
  final int itemCount;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final double amountToFreeDelivery;
  final double freeDeliveryThreshold;
  final double minOrderAmount;
  final bool canCheckout;
  final String? couponCode;
  final String? couponError;

  CartData({
    required this.items,
    required this.itemCount,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.amountToFreeDelivery,
    required this.freeDeliveryThreshold,
    required this.minOrderAmount,
    required this.canCheckout,
    required this.couponCode,
    required this.couponError,
  });

  factory CartData.empty() => CartData(
        items: <CartItem>[],
        itemCount: 0,
        subtotal: 0,
        deliveryFee: 0,
        discount: 0,
        total: 0,
        amountToFreeDelivery: 0,
        freeDeliveryThreshold: 0,
        minOrderAmount: 0,
        canCheckout: false,
        couponCode: null,
        couponError: null,
      );

  factory CartData.fromJson(Map<String, dynamic> j) {
    final s = j['summary'] is Map<String, dynamic> ? j['summary'] as Map<String, dynamic> : <String, dynamic>{};
    final c = j['coupon'] is Map<String, dynamic> ? j['coupon'] as Map<String, dynamic> : null;
    return CartData(
      items: asMapList(j['items']).map(CartItem.fromJson).toList(),
      itemCount: asInt(s['itemCount']),
      subtotal: asDouble(s['subtotal']),
      deliveryFee: asDouble(s['deliveryFee']),
      discount: asDouble(s['discount']),
      total: asDouble(s['total']),
      amountToFreeDelivery: asDouble(s['amountToFreeDelivery']),
      freeDeliveryThreshold: asDouble(s['freeDeliveryThreshold']),
      minOrderAmount: asDouble(s['minOrderAmount']),
      canCheckout: s['canCheckout'] == true,
      couponCode: c == null ? null : asString(c['code']),
      couponError: j['couponError']?.toString(),
    );
  }

  bool get isEmpty => items.isEmpty;
}

class OrderItem {
  final String name;
  final String unit;
  final String image;
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  OrderItem({
    required this.name,
    required this.unit,
    required this.image,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        name: asString(j['productName']),
        unit: asString(j['productUnit']),
        image: imgUrl(j['productImage']),
        unitPrice: asDouble(j['unitPrice']),
        quantity: asInt(j['quantity'], 1),
        lineTotal: asDouble(j['lineTotal']),
      );
}

class StatusEvent {
  final String? from;
  final String to;
  final String note;
  final String actor;
  final String createdAt;

  StatusEvent({required this.from, required this.to, required this.note, required this.actor, required this.createdAt});

  factory StatusEvent.fromJson(Map<String, dynamic> j) => StatusEvent(
        from: j['fromStatus']?.toString(),
        to: asString(j['toStatus']),
        note: asString(j['note']),
        actor: asString(j['actorName']),
        createdAt: asString(j['createdAt']),
      );
}

class Order {
  final String id;
  final String orderNumber;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String addressLine;
  final String city;
  final String area;
  final String notes;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String couponCode;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final double amountPaid;
  final String adminNote;
  final String cancelReason;
  final int itemCount;
  final List<OrderItem> items;
  final List<String> nextStatuses;
  final bool canCancel;
  final List<StatusEvent> history;
  final String createdAt;

  Order({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.addressLine,
    required this.city,
    required this.area,
    required this.notes,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.couponCode,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.amountPaid,
    required this.adminNote,
    required this.cancelReason,
    required this.itemCount,
    required this.items,
    required this.nextStatuses,
    required this.canCancel,
    required this.history,
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: asString(j['id']),
        orderNumber: asString(j['orderNumber']),
        customerName: asString(j['customerName']),
        customerEmail: asString(j['customerEmail']),
        customerPhone: asString(j['customerPhone']),
        addressLine: asString(j['addressLine']),
        city: asString(j['city']),
        area: asString(j['area']),
        notes: asString(j['notes']),
        subtotal: asDouble(j['subtotal']),
        deliveryFee: asDouble(j['deliveryFee']),
        discount: asDouble(j['discount']),
        total: asDouble(j['total']),
        couponCode: asString(j['couponCode']),
        status: asString(j['status'], 'PENDING'),
        paymentMethod: asString(j['paymentMethod'], 'COD'),
        paymentStatus: asString(j['paymentStatus'], 'UNPAID'),
        amountPaid: asDouble(j['amountPaid']),
        adminNote: asString(j['adminNote']),
        cancelReason: asString(j['cancelReason']),
        itemCount: asInt(j['itemCount']),
        items: asMapList(j['items']).map(OrderItem.fromJson).toList(),
        nextStatuses: (j['nextStatuses'] is List) ? (j['nextStatuses'] as List).map((e) => e.toString()).toList() : <String>[],
        canCancel: j['canCancel'] == true,
        history: asMapList(j['statusHistory']).map(StatusEvent.fromJson).toList(),
        createdAt: asString(j['createdAt']),
      );

  double get balanceDue {
    final due = total - amountPaid;
    return due < 0 ? 0 : due;
  }
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool isActive;
  final Set<String> permissions;
  final int orderCount;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isActive,
    required this.permissions,
    required this.orderCount,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: asString(j['id']),
        name: asString(j['name']),
        email: asString(j['email']),
        phone: asString(j['phone']),
        role: asString(j['role'], 'CUSTOMER'),
        isActive: j['isActive'] != false,
        permissions: (j['permissions'] is List) ? (j['permissions'] as List).map((e) => e.toString()).toSet() : <String>{},
        orderCount: asInt(j['orderCount']),
      );

  bool get isStaff => role == 'ADMIN' || role == 'MANAGER' || role == 'SUPPORT';
  bool can(String permission) => permissions.contains(permission);
}

class PaymentMethod {
  final String code;
  final String label;
  final String instructions;
  final bool enabled;

  PaymentMethod({required this.code, required this.label, required this.instructions, required this.enabled});
}

class SiteConfig {
  final String storeName;
  final String supportEmail;
  final String supportPhone;
  final String whatsapp;
  final String businessHours;
  final String announcement;
  final double deliveryFee;
  final double freeThreshold;
  final double minOrder;
  final String estimate;
  final List<PaymentMethod> payments;

  SiteConfig({
    required this.storeName,
    required this.supportEmail,
    required this.supportPhone,
    required this.whatsapp,
    required this.businessHours,
    required this.announcement,
    required this.deliveryFee,
    required this.freeThreshold,
    required this.minOrder,
    required this.estimate,
    required this.payments,
  });

  factory SiteConfig.defaults() => SiteConfig(
        storeName: 'Adee Foods',
        supportEmail: 'admin@adeefoods.com',
        supportPhone: '+92 300 6948930',
        whatsapp: '',
        businessHours: '9:00 am - 9:00 pm, every day',
        announcement: '',
        deliveryFee: 250,
        freeThreshold: 3000,
        minOrder: 0,
        estimate: 'Same day or next day, depending on your area',
        payments: [
          PaymentMethod(code: 'COD', label: 'Cash on Delivery', instructions: 'Pay the rider in cash when your order arrives.', enabled: true),
        ],
      );

  factory SiteConfig.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(dynamic v) => v is Map<String, dynamic> ? v : <String, dynamic>{};
    final site = m(j['site']);
    final store = m(site['store']);
    final delivery = m(site['delivery']);
    final social = m(site['social']);
    final ann = m(site['announcement']);
    final pay = m(site['payments']);
    final methods = asMapList(pay['methods'])
        .map((e) => PaymentMethod(
              code: asString(e['code']),
              label: asString(e['label']),
              instructions: asString(e['instructions']),
              enabled: e['enabled'] != false,
            ))
        .where((e) => e.enabled)
        .toList();
    final d = SiteConfig.defaults();
    return SiteConfig(
      storeName: asString(store['name'], d.storeName),
      supportEmail: asString(store['supportEmail'], d.supportEmail),
      supportPhone: asString(store['supportPhone'], d.supportPhone),
      whatsapp: asString(social['whatsapp']),
      businessHours: asString(store['businessHours'], d.businessHours),
      announcement: ann['enabled'] == true ? asString(ann['text']) : '',
      deliveryFee: asDouble(delivery['fee'], d.deliveryFee),
      freeThreshold: asDouble(delivery['freeThreshold'], d.freeThreshold),
      minOrder: asDouble(delivery['minOrderAmount']),
      estimate: asString(delivery['estimate'], d.estimate),
      payments: methods.isEmpty ? d.payments : methods,
    );
  }
}
