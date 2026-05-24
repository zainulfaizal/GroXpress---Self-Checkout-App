<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use Illuminate\Http\Request;

// Handles product listing, product details, and barcode lookup for customers.
class ProductController extends Controller
{
    // GET /api/products
    // Get active products for customer home page.
    public function index(Request $request)
    {
        $q = trim((string) $request->query('q', ''));
        $category = trim((string) $request->query('category', ''));

        $query = Product::query()
            ->where('is_active', true);

        if ($q !== '') {
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('barcode', 'like', "%{$q}%")
                    ->orWhere('category', 'like', "%{$q}%");
            });
        }

        if ($category !== '' && strtolower($category) !== 'all') {
            $query->where('category', $category);
        }

        $products = $query
            ->orderBy('name', 'asc')
            ->get([
                'id',
                'barcode',
                'name',
                'category',
                'image_url',
                'price',
                'stock',
                'is_active',
                'created_at',
                'updated_at',
            ]);

        return response()->json([
            'success' => true,
            'data' => $products,
        ]);
    }

    // GET /api/products/{id}
    // Get details for one product.
    public function show($id)
    {
        // Customer can only open active product details.
        $product = Product::where('id', $id)
            ->where('is_active', true)
            ->first([
                'id',
                'barcode',
                'name',
                'category',
                'image_url',
                'price',
                'stock',
                'is_active',
                'created_at',
                'updated_at',
            ]);

        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => $product,
        ]);
    }

    // GET /api/products/barcode/{barcode}
    // Find one active product using barcode scan.
    public function findByBarcode($barcode)
    {
        // Barcode scan must match an active product.
        $product = Product::where('barcode', $barcode)
            ->where('is_active', true)
            ->first([
                'id',
                'barcode',
                'name',
                'category',
                'image_url',
                'price',
                'stock',
                'is_active',
                'created_at',
                'updated_at',
            ]);

        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => $product,
        ]);
    }
}