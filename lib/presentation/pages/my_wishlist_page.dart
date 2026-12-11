import 'package:flutter/material.dart';
import '../../core/services/wishlist_service.dart';
import '../widgets/property_card.dart';

class MyWishlistPage extends StatefulWidget {
  const MyWishlistPage({super.key});

  @override
  State<MyWishlistPage> createState() => _MyWishlistPageState();
}

class _MyWishlistPageState extends State<MyWishlistPage> {
  @override
  void initState() {
    super.initState();
    WishlistService.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wishlist'),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: WishlistService.instance,
        builder: (context, _) {
          final items = WishlistService.instance.items;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No saved properties yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap the heart icon on any property card to save it here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final prop = items[index];
              return PropertyCard(
                imageUrl: prop.images.isNotEmpty
                    ? prop.images[0]
                    : 'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267',
                name: prop.name,
                location: prop.address ?? 'Dubai',
                price: prop.priceLabel,
                rating: 4.8,
                isAvailable: true,
                floorCount: prop.floorCount,
                roomCount: prop.roomCount,
                showWishlistButton: true,
                isWishlisted: true,
                onWishlistToggle: () => WishlistService.instance.toggle(prop),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    '/property-details',
                    arguments: prop,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
