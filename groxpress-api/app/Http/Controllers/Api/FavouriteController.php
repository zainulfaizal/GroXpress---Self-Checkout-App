<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

// Handles customer favourite products.
class FavouriteController extends Controller
{
    // GET /api/favourites (protected)
    // Get the logged-in customer favourite products.
    public function index(Request $request)
    {
        $userId = $request->user()->id;

        $products = DB::table('favourites as f')
            ->join('products as p', 'p.id', '=', 'f.product_id')
            ->where('f.user_id', $userId)
            ->where('p.is_active', true)
            ->orderBy('f.created_at', 'desc')
            ->get([
                'p.id',
                'p.barcode',
                'p.name',
                'p.category',
                'p.image_url',
                'p.price',
                'p.stock',
                'p.is_active',
                'p.created_at',
                'p.updated_at',
            ]);

        return response()->json([
            'success' => true,
            'data' => $products,
        ]);
    }

    // POST /api/favourites/toggle (protected)
    // body: { "product_id": 1 } OR { "barcode": "955..." }
    // Add product to favourites or remove it if already saved.
    public function toggle(Request $request)
    {
        $userId = $request->user()->id;

        // Validate selected product before toggling favourite.
        $request->validate([
            'product_id' => 'nullable|integer',
            'barcode' => 'nullable|string',
        ]);

        $product = null;

        if ($request->filled('product_id')) {
            $product = DB::table('products')
                ->where('id', $request->integer('product_id'))
                ->first();
        } elseif ($request->filled('barcode')) {
            $product = DB::table('products')
                ->where('barcode', $request->string('barcode'))
                ->first();
        }

        if (!$product) {
            return response()->json(['success' => false, 'message' => 'Product not found'], 404);
        }

        // Check existing
        $exists = DB::table('favourites')
            ->where('user_id', $userId)
            ->where('product_id', $product->id)
            ->exists();

        if ($exists) {
            DB::table('favourites')
                ->where('user_id', $userId)
                ->where('product_id', $product->id)
                ->delete();

            return response()->json([
                'success' => true,
                'favourited' => false,
            ]);
        }

        // Otherwise save the product as favourite.
        DB::table('favourites')->insert([
            'user_id' => $userId,
            'product_id' => $product->id,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'favourited' => true,
        ]);
    }
}