<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerSupportMessage extends Model
{
    protected $fillable = [
        'ticket_id',
        'sender_user_id',
        'message',
    ];

    public function sender()
    {
        return $this->belongsTo(User::class, 'sender_user_id');
    }

    public function ticket()
    {
        return $this->belongsTo(CustomerSupport::class, 'ticket_id');
    }
}