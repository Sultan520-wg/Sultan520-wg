<x-layouts::admin>

    <h1 class="text-2xl text-red-500 font-bold  mb-4">Reserveringen Overzicht</h1>

    @if (session('status'))
        <div class="mb-4 rounded bg-green-100 p-3 text-green-800">
            {{ session('status') }}
        </div>
    @endif

    <table class="w-full border-collapse">
        <thead>
        <tr class="bg-gray-200">
            <th class="border p-2">Naam</th>
            <th class="border p-2">Email</th>
            <th class="border p-2">Telefoon</th>
            <th class="border p-2">Aankomst</th>
            <th class="border p-2">Vertrek</th>
            <th class="border p-2">Type</th>
            <th class="border p-2">Opmerking</th>
            <th class="border p-2">Prijs</th>
            <th class="border p-2">Acties</th>
        </tr>
        </thead>

        <tbody>
        @foreach ($reservations as $res)
            <tr>
                <td class="border p-2">{{ $res->name }}</td>
                <td class="border p-2">{{ $res->email }}</td>
                <td class="border p-2">{{ $res->phone }}</td>
                <td class="border p-2">{{ $res->arrival_date }}</td>
                <td class="border p-2">{{ $res->departure_date }}</td>
                <td class="border p-2">{{ $res->type }}</td>
                <td class="border p-2">{{ $res->notes }}</td>
                <td class="border p-2">&euro;{{ $res->price }}</td>
                <td class="border p-2 whitespace-nowrap">
                    <a href="{{ route('admin.reservations.edit', $res) }}" class="text-blue-600">Bewerken</a>
                    |
                    <form action="{{ route('admin.reservations.destroy', $res) }}" method="POST" style="display:inline;" onsubmit="return confirm('Weet je zeker dat je deze reservering wilt verwijderen?');">
                        @csrf
                        @method('DELETE')
                        <button type="submit" class="text-red-600" style="background:none; border:0; padding:0; cursor:pointer;">
                            Verwijderen
                        </button>
                    </form>
                </td>
            </tr>
        @endforeach
        </tbody>
    </table>
</x-layouts::admin>
