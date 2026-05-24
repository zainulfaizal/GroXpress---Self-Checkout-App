<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Product extends Model
{
    use HasFactory;

    // Product details that admin can create or update
    protected $fillable = [
        'barcode',
        'name',
        'category',
        'price',
        'stock',
        'image_url',
        'is_active',
    ];

    // Format price and active status properly when used by Laravel
    protected $casts = [
        'price' => 'decimal:2',
        'is_active' => 'boolean',
    ];
}
