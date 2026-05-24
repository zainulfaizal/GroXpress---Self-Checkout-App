<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class QrVerification extends Model
{
    protected $fillable = [
    'receipt_id',
    'scanned_qr_token',
    'verified_by_user_id',
    'verification_status',
    'message',
    'verified_at',
];
    protected $casts = [
        'verified_at' => 'datetime',
    ];

    public function receipt()
    {
        return $this->belongsTo(Receipt::class);
    }

    public function verifiedBy()
    {
        return $this->belongsTo(User::class, 'verified_by_user_id');
    }
}
