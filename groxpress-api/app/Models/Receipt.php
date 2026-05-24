<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Receipt extends Model
{
    use HasFactory;

    // Receipt data created after checkout
    protected $fillable = [
        'transaction_id',
        'receipt_qr_code',
        'issued_at',
    ];

    // Convert issued_at into a date/time object
    protected $casts = [
        'issued_at' => 'datetime',
    ];

    // Receipt belongs to one transaction/order
    public function transaction()
    {
        return $this->belongsTo(Transaction::class);
    }

    // Get the latest verification result for this receipt
    public function verification()
    {
        return $this->hasOne(QrVerification::class)->latestOfMany('verified_at');
    }

    // Keep all verification attempts for scan history
    public function verifications()
    {
        return $this->hasMany(QrVerification::class);
    }
}
