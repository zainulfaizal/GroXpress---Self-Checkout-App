<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Transaction extends Model
{
    use HasFactory;

    // Main order/payment details saved after checkout
    protected $fillable = [
        'user_id',
        'payment_method',
        'payment_status',
        'total_amount',
    ];

    // Transaction belongs to the customer who made the order
    public function user()
    {
        return $this->belongsTo(User::class);
    }

    // One transaction can have many purchased items
    public function items()
    {
        return $this->hasMany(TransactionItem::class);
    }

    // One transaction has one receipt with a QR token
    public function receipt()
    {
        return $this->hasOne(Receipt::class);
    }
}
