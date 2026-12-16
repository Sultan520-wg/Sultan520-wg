<x-layouts::admin>
    <h1 class="text-2xl text-red-500 font-bold mb-4">Reservering bewerken</h1>

    @if ($errors->any())
        <div class="mb-4 rounded bg-red-100 p-3 text-red-800">
            <strong>Controleer de gegevens:</strong>
            <ul>
                @foreach ($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <form action="{{ route('admin.reservations.update', $reservation) }}" method="POST" class="max-w-2xl">
        @csrf
        @method('PUT')

        <div class="mb-4">
            <label class="block mb-1">Naam</label>
            <input class="w-full border p-2" type="text" name="name" value="{{ old('name', $reservation->name) }}" required>
        </div>

        <div class="mb-4">
            <label class="block mb-1">Email</label>
            <input class="w-full border p-2" type="email" name="email" value="{{ old('email', $reservation->email) }}" required>
        </div>

        <div class="mb-4">
            <label class="block mb-1">Telefoon</label>
            <input class="w-full border p-2" type="tel" name="phone" value="{{ old('phone', $reservation->phone) }}">
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div class="mb-4">
                <label class="block mb-1">Aankomst</label>
                <input class="w-full border p-2" type="date" name="arrival_date" value="{{ old('arrival_date', $reservation->arrival_date) }}" required>
            </div>

            <div class="mb-4">
                <label class="block mb-1">Vertrek</label>
                <input class="w-full border p-2" type="date" name="departure_date" value="{{ old('departure_date', $reservation->departure_date) }}" required>
            </div>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div class="mb-4">
                <label class="block mb-1">Aantal personen</label>
                <select class="w-full border p-2" name="persons" required>
                    @for ($i = 1; $i <= 6; $i++)
                        <option value="{{ $i }}" @selected(old('persons', $reservation->persons) == $i)>{{ $i }}</option>
                    @endfor
                </select>
            </div>

            <div class="mb-4">
                <label class="block mb-1">Type</label>
                <select class="w-full border p-2" name="type" required>
                    <option value="Huizen" @selected(old('type', $reservation->type) === 'Huizen')>Huizen</option>
                    <option value="Tenten" @selected(old('type', $reservation->type) === 'Tenten')>Tenten</option>
                    <option value="Camper" @selected(old('type', $reservation->type) === 'Camper')>Camper</option>
                </select>
            </div>
        </div>

        <div class="mb-4">
            <label class="block mb-1">Opmerking</label>
            <textarea class="w-full border p-2" name="notes" rows="4">{{ old('notes', $reservation->notes) }}</textarea>
        </div>

        <div class="flex gap-3">
            <button type="submit" class="rounded bg-blue-600 px-4 py-2 text-black">Opslaan</button>
            <a href="{{ route('admin.reservations') }}" class="rounded bg-gray-200 px-4 py-2 text-gray-800">Annuleren</a>
        </div>
    </form>
</x-layouts::admin>
