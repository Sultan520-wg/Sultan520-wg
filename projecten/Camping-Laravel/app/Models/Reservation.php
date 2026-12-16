<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Reservation extends Model
{
    protected $fillable = [
        'name',
        'email',
        'phone',
        'persons',
        'arrival_date',
        'departure_date',
        'type',
        'price',
        'notes',
    ];
}
