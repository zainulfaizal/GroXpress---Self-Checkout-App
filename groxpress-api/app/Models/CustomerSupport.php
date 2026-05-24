<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerSupport extends Model
{
    // Use the customer_support table for support tickets
    protected $table = 'customer_support';

    // Fields that can be saved when creating or updating a ticket
    protected $fillable = [
        'user_id',
        'assigned_to_user_id',
        'issue_type',
        'description',
        'status',
        'resolved_at'
    ];

    // Convert resolved_at into a date/time object
    protected $casts = [
        'resolved_at' => 'datetime'
    ];

    // Ticket belongs to the customer who created it
    public function user()
    {
        return $this->belongsTo(User::class);
    }

    // Ticket can be assigned to an admin/staff user
    public function assignedTo()
    {
        return $this->belongsTo(User::class, 'assigned_to_user_id');
    }

    // Ticket can have many chat/reply messages
    public function messages()
    {
        return $this->hasMany(\App\Models\CustomerSupportMessage::class, 'ticket_id')->orderBy('created_at');
    }
}
