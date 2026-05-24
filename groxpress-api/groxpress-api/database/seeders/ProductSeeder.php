<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Product;

class ProductSeeder extends Seeder
{
    public function run(): void
    {
        $items = [
            // Beverages
            ['9551001000001', 'Milo UHT 200ml', 'Beverages', 2.50, 300],
            ['9551001000002', '100PLUS Original 500ml', 'Beverages', 2.80, 250],
            ['9551001000003', 'Spritzer Mineral Water 1.5L', 'Beverages', 2.20, 280],
            ['9551001000004', 'F&amp;N Orange 1L', 'Beverages', 4.90, 180],
            ['9551001000005', 'Nescafe Original Can 240ml', 'Beverages', 3.20, 220],

            // Snacks
            ['9551001000011', 'Potato Chips BBQ 60g', 'Snacks', 3.90, 200],
            ['9551001000012', 'Chocolate Bar 40g', 'Snacks', 2.60, 240],
            ['9551001000013', 'Biscuit Cream Sandwich 100g', 'Snacks', 3.50, 210],
            ['9551001000014', 'Peanut Crackers 120g', 'Snacks', 4.20, 160],
            ['9551001000015', 'Jelly Cup Mixed 6pcs', 'Snacks', 5.90, 140],

            // Instant Food
            ['9551001000021', 'Maggi Curry 5-pack', 'Instant Food', 6.90, 180],
            ['9551001000022', 'Instant Cup Noodles Tom Yum', 'Instant Food', 3.20, 190],
            ['9551001000023', 'Sardin Tin 425g', 'Instant Food', 7.90, 120],
            ['9551001000024', 'Tuna Chunk Tin 185g', 'Instant Food', 6.50, 110],
            ['9551001000025', 'Instant Oatmeal 500g', 'Instant Food', 9.90, 90],

            // Dairy
            ['9551001000031', 'Fresh Milk 1L', 'Dairy', 6.50, 160],
            ['9551001000032', 'Yogurt Drink 700ml', 'Dairy', 7.20, 130],
            ['9551001000033', 'Cheddar Cheese Slices 200g', 'Dairy', 10.90, 80],
            ['9551001000034', 'Butter Salted 250g', 'Dairy', 12.50, 70],
            ['9551001000035', 'Eggs Grade A (10pcs)', 'Dairy', 7.80, 150],

            // Bakery
            ['9551001000041', 'Gardenia White Bread 400g', 'Bakery', 3.60, 120],
            ['9551001000042', 'Wholemeal Bread 400g', 'Bakery', 4.50, 90],
            ['9551001000043', 'Chocolate Bun 4pcs', 'Bakery', 5.20, 80],
            ['9551001000044', 'Croissant 2pcs', 'Bakery', 6.90, 60],
            ['9551001000045', 'Muffin Vanilla 2pcs', 'Bakery', 6.50, 70],

            // Household
            ['9551001000051', 'Dishwashing Liquid 600ml', 'Household', 6.90, 140],
            ['9551001000052', 'Laundry Detergent Powder 1.8kg', 'Household', 16.90, 90],
            ['9551001000053', 'Toilet Tissue 10 rolls', 'Household', 12.50, 100],
            ['9551001000054', 'Trash Bag Large 20pcs', 'Household', 8.90, 120],
            ['9551001000055', 'Floor Cleaner 1L', 'Household', 9.90, 90],

            // Personal Care
            ['9551001000061', 'Shampoo Anti-Dandruff 320ml', 'Personal Care', 13.90, 110],
            ['9551001000062', 'Body Wash 900ml', 'Personal Care', 15.90, 90],
            ['9551001000063', 'Toothpaste 150g', 'Personal Care', 7.90, 150],
            ['9551001000064', 'Toothbrush Soft 2pcs', 'Personal Care', 6.50, 160],
            ['9551001000065', 'Deodorant Spray 150ml', 'Personal Care', 12.90, 80],

            // Frozen
            ['9551001000071', 'Frozen Nuggets 1kg', 'Frozen', 18.90, 70],
            ['9551001000072', 'Frozen Fries 1kg', 'Frozen', 9.90, 80],
            ['9551001000073', 'Frozen Dumplings 600g', 'Frozen', 12.90, 60],
            ['9551001000074', 'Ice Cream Vanilla 1L', 'Frozen', 15.90, 50],
            ['9551001000075', 'Frozen Fish Fillet 700g', 'Frozen', 19.90, 45],

            // Fruits
            ['9551001000081', 'Banana (1kg)', 'Fruits', 6.50, 90],
            ['9551001000082', 'Apple Red (1kg)', 'Fruits', 9.90, 80],
            ['9551001000083', 'Orange (1kg)', 'Fruits', 8.90, 70],
            ['9551001000084', 'Grapes Green (500g)', 'Fruits', 12.90, 60],
            ['9551001000085', 'Watermelon (1pc)', 'Fruits', 10.90, 40],

            // Vegetables
            ['9551001000091', 'Broccoli (1pc)', 'Vegetables', 5.90, 70],
            ['9551001000092', 'Carrot (1kg)', 'Vegetables', 4.90, 90],
            ['9551001000093', 'Tomato (1kg)', 'Vegetables', 6.90, 80],
            ['9551001000094', 'Onion (1kg)', 'Vegetables', 5.90, 100],
            ['9551001000095', 'Potato (1kg)', 'Vegetables', 5.50, 110],
        ];

        foreach ($items as $it) {
            [$barcode, $name, $category, $price, $stock] = $it;

            Product::updateOrCreate(
                ['barcode' => $barcode],
                [
                    'name' => $name,
                    'category' => $category,
                    'price' => $price,
                    'stock' => $stock,
                    'is_active' => true,
                    // Stable demo images (unique per barcode)
                    'image_url' => "https://picsum.photos/seed/{$barcode}/200/200",
                ]
            );
        }
    }
}