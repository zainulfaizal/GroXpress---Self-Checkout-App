<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CustomerSupport extends Model
{
    protected $table = 'customer_support';

    protected $fillable = [
        'user_id',
        'assigned_to_user_id',
        'issue_type',
        'description',
        'status',
        'resolved_at'
    ];

    protected $casts = [
        'resolved_at' => 'datetime'
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function assignedTo()
    {
        return $this->belongsTo(User::class, 'assigned_to_user_id');
    }

    public function messages()
{
    return $this->hasMany(\App\Models\CustomerSupportMessage::class, 'ticket_id')->orderBy('created_at');
}
}