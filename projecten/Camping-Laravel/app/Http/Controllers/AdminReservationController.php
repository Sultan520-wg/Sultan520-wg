<?php

namespace App\Http\Controllers;

use App\Models\Reservation;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminReservationController extends Controller
{
    public function index()
    {
        $reservations = Reservation::latest()->get();

        return view('admin.reservations.index', compact('reservations'));
    }

    public function edit(Reservation $reservation)
    {
        return view('admin.reservations.edit', compact('reservation'));
    }

    public function update(Request $request, Reservation $reservation)
    {
        $validated = $this->validateReservation($request);

        $reservation->update([
            ...$validated,
            'price' => $this->calculatePrice($validated),
        ]);

        return redirect()
            ->route('admin.reservations')
            ->with('status', 'Reservering bijgewerkt.');
    }

    public function destroy(Reservation $reservation)
    {
        $reservation->delete();

        return redirect()
            ->route('admin.reservations')
            ->with('status', 'Reservering verwijderd.');
    }

    private function validateReservation(Request $request): array
    {
        $validated = $request->validate([
            'arrival_date' => ['required', 'date'],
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
            back()
                ->withErrors(['departure_date' => 'Je kunt maximaal 21 nachten achter elkaar reserveren.'])
                ->withInput()
                ->throwResponse();
        }

        return $validated;
    }

    private function calculatePrice(array $reservation): int
    {
        $arrival = new \DateTimeImmutable($reservation['arrival_date']);
        $departure = new \DateTimeImmutable($reservation['departure_date']);
        $nights = (int) $arrival->diff($departure)->format('%a');
        $placePrice = $reservation['type'] === 'Huizen' ? 35 : 25;
        $personsPrice = $reservation['persons'] * 6;

        return ($placePrice + $personsPrice) * $nights;
    }
}
