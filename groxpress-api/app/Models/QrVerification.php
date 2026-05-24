<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class QrVerification extends Model
{
    // QR scan result saved after admin verifies a receipt
    protected $fillable = [
        'receipt_id',
        'scanned_qr_token',
        'verified_by_user_id',
        'verification_status',
        'message',
        'verified_at',
    ];

    // Convert verified_at into a date/time object
    protected $casts = [
        'verified_at' => 'datetime',
    ];

    // Each QR verification belongs to one receipt
    public function receipt()
    {
        return $this->belongsTo(Receipt::class);
    }

    // Store which admin/staff verified the QR
    public function verifiedBy()
    {
        return $this->belongsTo(User::class, 'verified_by_user_id');
    }
}
