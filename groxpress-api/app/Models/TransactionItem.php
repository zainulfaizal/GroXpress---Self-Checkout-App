<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class TransactionItem extends Model
{
    use HasFactory;

    // Product line details inside one transaction
    protected $fillable = [
        'transaction_id',
        'product_id',
        'quantity',
        'price',
        'subtotal',
    ];

    // Item belongs to one transaction/order
    public function transaction()
    {
        return $this->belongsTo(Transaction::class);
    }

    // Item belongs to one product
    public function product()
    {
        return $this->belongsTo(Product::class);
    }
}
