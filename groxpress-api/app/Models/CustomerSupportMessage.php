<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerSupportMessage extends Model
{
    // Fields that can be saved for each support reply
    protected $fillable = [
        'ticket_id',
        'sender_user_id',
        'message',
    ];

    // Message belongs to the user who sent it
    public function sender()
    {
        return $this->belongsTo(User::class, 'sender_user_id');
    }

    // Message belongs to one support ticket
    public function ticket()
    {
        return $this->belongsTo(CustomerSupport::class, 'ticket_id');
    }
}
