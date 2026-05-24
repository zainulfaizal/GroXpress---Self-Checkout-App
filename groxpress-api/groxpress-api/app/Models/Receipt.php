<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Receipt extends Model
{
    use HasFactory;

    protected $fillable = [
        'transaction_id',
        'receipt_qr_code',
        'issued_at',
    ];

    protected $casts = [
        'issued_at' => 'datetime',
    ];

    public function transaction()
    {
        return $this->belongsTo(Transaction::class);
    }

    public function verification()
    {
        return $this->hasOne(QrVerification::class)->latestOfMany('verified_at');
    }

    public function verifications()
    {
        return $this->hasMany(QrVerification::class);
    }
}
