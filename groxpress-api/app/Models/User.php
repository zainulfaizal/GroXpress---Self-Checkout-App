<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    // User details allowed for registration/profile update
    protected $fillable = [
        'name',
        'email',
        'password',
        'role',
    ];

    // Hide sensitive fields when returning user data as JSON
    protected $hidden = [
        'password',
        'remember_token',
    ];

    // Convert email_verified_at into a date/time object
    protected $casts = [
        'email_verified_at' => 'datetime',
    ];
}
