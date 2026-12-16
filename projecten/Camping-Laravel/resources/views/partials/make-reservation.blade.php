<!DOCTYPE html>
<html lang="nl" class="html">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Camping De Dennen</title>
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="body">
@php
    $defaultArrivalDate = now()->toDateString();
    $defaultDepartureDate = now()->addDay()->toDateString();
@endphp
<div class="content-block">
<header class="w-full lg:max-w-4xl max-w-83.75 text-sm mb-6 not-has-[nav]:hidden">
    @if (Route::has('login'))
        <nav class="flex items-center justify-end gap-4">
            @auth
                <a
                    href="{{ route('dashboard') }}"
                    class="inline-block px-5 py-1.5 text-[#EDEDEC]  border border-[#9E9E9A] hover:border-[#62605b] rounded-sm text-sm leading-normal"
                >
                    Dashboard
                </a>
            @else
                <a
                    href="{{ route('login') }}"
                    class="inline-block px-5 py-1.5 text-[#EDEDEC]  border border-[#9E9E9A] hover:border-[#62605b] rounded-sm text-sm leading-normal"
                >
                    Log in
                </a>

                @if (Route::has('register'))
                    <a
                        href="{{ route('register') }}"
                        class="inline-block px-5 py-1.5 text-[#EDEDEC]  border border-[#9E9E9A] hover:border-[#62605b] rounded-sm text-sm leading-normal">
                        Register
                    </a>
                @endif
            @endauth
        </nav>
    @endif
</header>

    @if ($errors->any())
        <div class="reservation-form" style="margin-bottom: 16px;">
            <strong>Controleer je reservering:</strong>
            <ul>
                @foreach ($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <form id="reservationForm" class="reservation-form" action="{{ route('reservations.store') }}" method="POST">
        @csrf
        <span class="form-subtitle">RESERVEREN</span>
        <h2 class="form-title">Maak je reservering</h2>
        <p class="form-desc">Vul je gegevens in en bekijk direct een schatting.</p>

        <div class="form-row">
            <div class="form-group">
                <label>Aankomst</label>
                <input type="date" id="aankomst" name="arrival_date" value="{{ old('arrival_date', $defaultArrivalDate) }}" required>
            </div>
            <div class="form-group">
                <label>Vertrek</label>
                <input type="date" id="vertrek" name="departure_date" value="{{ old('departure_date', $defaultDepartureDate) }}" required>
            </div>
        </div>
        <div class="form-row">
            <div class="form-group">
                <label>Aantal personen</label>
                <select id="personen" name="persons" required>
                    @for ($i = 1; $i <= 6; $i++)
                        <option value="{{ $i }}" @selected(old('persons', '1') == $i)>{{ $i }} {{ $i === 1 ? 'persoon' : 'personen' }}</option>
                    @endfor
                </select>
            </div>

            <div class="form-group">
                <label>Camping plek</label>
                <select id="campingplek" name="type" required>
                    <option value="Huizen" @selected(old('type') === 'Huizen')>Huizen</option>
                    <option value="Tenten" @selected(old('type') === 'Tenten')>Tenten</option>
                    <option value="Camper" @selected(old('type') === 'Camper')>Camper</option>
                </select>
            </div>
        </div>



        <div class="form-group full-width">
            <label>Naam</label>
            <input type="text" name="name" value="{{ old('name') }}" placeholder="Voor- en achternaam" required>
        </div>

        <div class="form-group full-width">
            <label>E-mailadres</label>
            <input type="email" name="email" value="{{ old('email') }}" placeholder="demo@example.invalid" required>
        </div>

        <div class="form-group full-width">
            <label>Telefoonnummer</label>
            <input type="tel" name="phone" value="{{ old('phone') }}" placeholder="06 12345678">
        </div>

        <div class="form-group full-width">
            <label>Opmerking</label>
            <textarea rows="3" name="notes" placeholder="Bijvoorbeeld: voorkeur voor schaduw, hond mee, late aankomst...">{{ old('notes') }}</textarea>
        </div>

        <div class="price-box">
            <div class="price-header">
                <span>Prijsschatting</span>
            </div>
            <div class="price-row">
                <span>Nachten</span>
                <strong>3</strong> </div>
            <div class="price-row">
                <span>Plekprijs</span>
                <strong>€ 25 / nacht</strong>
            </div>
            <div class="price-row">
                <span>Personen</span>
                <strong>€ 12 / nacht</strong>
            </div>
            <div class="price-total">
                <span>Totaal</span>
                <span>€ 111</span>
            </div>
        </div>

        <button type="submit" id="submitBtn" class="submit-btn" disabled style="opacity: 0.5; cursor: not-allowed;">
            Reservering aanvragen
        </button>
    </form>

</div>
<script>
    function controleerDatums() {
        const aankomstInput = document.getElementById('aankomst');
        const vertrekInput = document.getElementById('vertrek');

        if (!aankomstInput || !vertrekInput || !aankomstInput.value || !vertrekInput.value) return;

        const aankomstDatum = new Date(aankomstInput.value);
        const vertrekDatum = new Date(vertrekInput.value);

        const tijdsVerschil = vertrekDatum - aankomstDatum;
        const aantalNachten = Math.ceil(tijdsVerschil / (1000 * 60 * 60 * 24));

        // 21 dagen controle
        if (aantalNachten < 1) {
            alert("Oeps! Je moet minimaal 1 nacht reserveren.");
            const volgendeDag = new Date(aankomstDatum);
            volgendeDag.setDate(volgendeDag.getDate() + 1);
            vertrekInput.value = volgendeDag.toISOString().split('T')[0];
            controleerDatums();
            return;
        }

        if (aantalNachten > 21) {
            alert("Je kunt maximaal 21 nachten achter elkaar reserveren.");
            const maxDag = new Date(aankomstDatum);
            maxDag.setDate(maxDag.getDate() + 21);
            vertrekInput.value = maxDag.toISOString().split('T')[0];
            controleerDatums();
            return;
        }

        updatePrijsBlok(aantalNachten);
    }

    function updatePrijsBlok(nachten) {
        const campingPlekSelect = document.getElementById('campingplek');
        const personenSelect = document.getElementById('personen');

        const gekozenPlek = campingPlekSelect ? campingPlekSelect.value : 'Tenten';
        const aantalPersonen = personenSelect ? parseInt(personenSelect.value, 10) : 2;

        // 1. Plekprijs bepalen
        let plekPrijsPerNacht = 25;
        if (gekozenPlek === 'Huizen') {
            plekPrijsPerNacht = 35;
        }

        // 2. Personenprijs (€ 6 per persoon)
        const personenPrijsPerNacht = aantalPersonen * 6;

        // 3. Totaal berekenen
        const totaalPrijs = (plekPrijsPerNacht + personenPrijsPerNacht) * nachten;

        // 4. Live in de HTML zetten
        const rijen = document.querySelectorAll('.price-box .price-row strong');
        if (rijen.length >= 3) {
            rijen[0].innerText = nachten;
            rijen[1].innerText = '€ ' + plekPrijsPerNacht + ' / nacht';
            rijen[2].innerText = '€ ' + personenPrijsPerNacht + ' / nacht';
        }

        const totaalElement = document.querySelector('.price-total span:last-child');
        if (totaalElement) {
            totaalElement.innerText = '€ ' + totaalPrijs;
        }
    }

    // Luister naar veranderingen op de pagina
    document.addEventListener('change', function() {
        controleerDatums();
    });

    // Start direct op bij het laden van de pagina
    document.addEventListener('DOMContentLoaded', function() {
        controleerDatums();
        // Formulier validatie voor de reserveerknop
        const form = document.getElementById('reservationForm');
        const submitBtn = document.getElementById('submitBtn');

        if (form && submitBtn) {
            form.addEventListener('input', function() {
                if (form.checkValidity()) {
                    submitBtn.removeAttribute('disabled');
                    submitBtn.style.opacity = '1';
                    submitBtn.style.cursor = 'pointer';
                } else {
                    submitBtn.setAttribute('disabled', 'true');
                    submitBtn.style.opacity = '0.5';
                    submitBtn.style.cursor = 'not-allowed';
                }
            });
        }
    });
</script>
</body>
</html>
