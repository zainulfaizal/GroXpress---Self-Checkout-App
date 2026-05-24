<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    // GET /api/products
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
    public function show($id)
    {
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
    public function findByBarcode($barcode)
    {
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