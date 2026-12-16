<?php

namespace App\Http\Controllers;

use App\Mail\ReservationConfirmation;
use App\Models\Reservation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\Rule;

class ReservationController extends Controller
{
    public function store(Request $request)
    {
        $validated = $request->validate([
            'arrival_date' => ['required', 'date', 'after_or_equal:today'],
            'departure_date' => ['required', 'date', 'after:arrival_date'],
            'persons' => ['required', 'integer', 'min:1', 'max:6'],
            'type' => ['required', Rule::in(['Huizen', 'Tenten', 'Camper'])],
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255'],
            'phone' => ['nullable', 'string', 'max:30'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $arrival = new \DateTimeImmutable($validated['arrival_date']);
        $departure = new \DateTimeImmutable($validated['departure_date']);
        $nights = (int) $arrival->diff($departure)->format('%a');

        if ($nights > 21) {
            return back()
                ->withErrors(['departure_date' => 'Je kunt maximaal 21 nachten achter elkaar reserveren.'])
                ->withInput();
        }

        $placePrice = $validated['type'] === 'Huizen' ? 35 : 25;
        $personsPrice = $validated['persons'] * 6;

        $reservation = Reservation::create([
            ...$validated,
            'price' => ($placePrice + $personsPrice) * $nights,
        ]);

        Mail::to($reservation->email)->send(new ReservationConfirmation($reservation));

        return redirect()->route('reservations.thanks');
    }
}
