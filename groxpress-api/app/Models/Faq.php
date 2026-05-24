<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Faq extends Model
{
    // Fields used for help center FAQ content
    protected $fillable = [
        'category',
        'question',
        'answer',
        'is_active',
        'sort_order',
    ];
}
