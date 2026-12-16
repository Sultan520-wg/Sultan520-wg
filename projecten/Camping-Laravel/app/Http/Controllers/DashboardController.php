<?php

namespace App\Http\Controllers;

use App\Models\Reservation;

class DashboardController extends Controller
{
    public function index()
    {
        $totalPlaces = 200;
        $totalReservations = Reservation::count();
        $availablePlaces = max(0, $totalPlaces - $totalReservations);

        return view('partials.dashboard', compact(
            'totalPlaces',
            'totalReservations',
            'availablePlaces',
        ));
    }
}
