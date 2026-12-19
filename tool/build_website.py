"""Builds the MyBudgetly website (static HTML for GitHub Pages) into website/.

Usage:  python3 tool/build_website.py [--base-url https://ownscreative.github.io]

The site is plain HTML, CSS and a little JavaScript: no frameworks, no third-party requests, no
cookies and no analytics. Every page exists in English (/) and Bahasa Melayu (/ms/).

Hand-maintained files in website/ that this script does not write:
  assets/css/site.css, assets/js/*.js, assets/fonts/*, assets/img/*   styles, scripts, images
  app-ads.txt                                                         AdMob seller declaration

Written by this script:
  index.html, features/, premium/, privacy/, terms/, support/ and the same under ms/,
  404.html, robots.txt, sitemap.xml, .nojekyll

The base URL is used only for canonical links, social-media previews and the sitemap; links
between pages are relative, so the site also works from any folder. Rebuild after changing it.
"""
import argparse
import re
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "website"
DEFAULT_BASE = "https://ownscreative.github.io"

EMAIL = "ownscreativestudio@gmail.com"
EFFECTIVE = {"en": "19 December 2026", "ms": "19 Disember 2026"}
LAUNCH_PRICE = "RM29.90"
REGULAR_PRICE = "RM49.90"
YEAR = "2026"

PAGES = ["", "features/", "premium/", "privacy/", "terms/", "support/"]

# 24px stroke icons (drawn for this site).
ICONS = {
    "tx": '<rect x="3" y="3" width="18" height="18" rx="4"/><path d="M7.5 8.5h9M7.5 12h9M7.5 15.5h5"/>',
    "budget": '<path d="M12 3a9 9 0 1 0 9 9h-9z"/><path d="M15 3.6A9 9 0 0 1 20.4 9H15z"/>',
    "wallet": '<path d="M4 7V6a2 2 0 0 1 2-2h11v3"/><rect x="3" y="7" width="18" height="13" rx="2.5"/>'
    '<path d="M16 13.5h2"/>',
    "bill": '<rect x="3" y="4.5" width="18" height="16" rx="2.5"/><path d="M3 9.5h18M8 2.5v4M16 2.5v4M7.5 14h3'
    'M7.5 17h6"/>',
    "debt": '<path d="M4 8h14l-3.5-3.5M20 16H6l3.5 3.5"/>',
    "goal": '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1.2"/>',
    "chart": '<path d="M4 20V11M10 20V5M16 20v-7M21 20H3"/>',
    "scan": '<path d="M4 8V5.5A1.5 1.5 0 0 1 5.5 4H8M16 4h2.5A1.5 1.5 0 0 1 20 5.5V8M20 16v2.5a1.5 1.5 0 0 1-1.5 1.5'
    'H16M8 20H5.5A1.5 1.5 0 0 1 4 18.5V16"/><path d="M8 9h8M8 12h8M8 15h5"/>',
    "shield": '<path d="M12 3l8 3v6c0 4.5-3.4 8.3-8 9-4.6-.7-8-4.5-8-9V6z"/><path d="M9 12l2 2 4-4"/>',
    "backup": '<path d="M12 3v11M7.5 9.5L12 14l4.5-4.5"/><path d="M4 16v2.5A2.5 2.5 0 0 0 6.5 21h11a2.5 2.5 0 0 0 '
    '2.5-2.5V16"/>',
    "globe": '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.4 2.6 3.6 5.6 3.6 9s-1.2 6.4-3.6 9c-2.4-2.6'
    '-3.6-5.6-3.6-9S9.6 5.6 12 3z"/>',
    "offline": '<path d="M2.5 8.8a15 15 0 0 1 4-2.6M10 5.1A15 15 0 0 1 21.5 8.8M5.3 12.5a10 10 0 0 1 2.9-1.9'
    'M13.6 10.6a10 10 0 0 1 5.1 1.9M8.6 15.8a5 5 0 0 1 6.8 0M12 19.5h.01M3 3l18 18"/>',
    "lock": '<rect x="4" y="10" width="16" height="11" rx="2.5"/><path d="M8 10V7a4 4 0 0 1 8 0v3M12 14.5v2.5"/>',
    "noaccount": '<circle cx="10" cy="8" r="4"/><path d="M3 20a7 7 0 0 1 11-5.7M16.5 16.5l4 4M20.5 16.5l-4 4"/>',
    "tag": '<path d="M3 12V4.5A1.5 1.5 0 0 1 4.5 3H12l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>',
    "bell": '<path d="M6 9a6 6 0 0 1 12 0c0 6.5 2.5 8 2.5 8h-17S6 15.5 6 9"/><path d="M10 20.5a2 2 0 0 0 4 0"/>',
    "lang": '<path d="M4 5h9M8.5 3v2M6 5c.8 3.5 3 6 6 7.5M11 5c-.8 3.5-3 6.5-7 8.5"/><path d="M13 21l4-9 4 9'
    'M14.4 18h5.2"/>',
    "star": '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>',
    "phone": '<rect x="6" y="2.5" width="12" height="19" rx="3"/><path d="M11 18.5h2"/>',
    "mail": '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M3.5 6.5L12 13l8.5-6.5"/>',
    "moon": '<path d="M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z"/>',
    "sun": '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2'
    'M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    "menu": '<path d="M4 7h16M4 12h16M4 17h16"/>',
    "play": '<path d="M6 3.8v16.4a1 1 0 0 0 1.5.9l13.4-8.2a1 1 0 0 0 0-1.7L7.5 2.9A1 1 0 0 0 6 3.8z"/>',
}


def icon(name, cls=""):
    c = f' class="{cls}"' if cls else ""
    return (
        f'<svg{c} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" '
        f'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{ICONS[name]}</svg>'
    )


# ---------------------------------------------------------------------------------------------
# Shared text
# ---------------------------------------------------------------------------------------------

T = {
    "en": {
        "lang_name": "English",
        "nav": [("", "Home"), ("features/", "Features"), ("premium/", "Premium"), ("support/", "Support")],
        "skip": "Skip to content",
        "menu": "Menu",
        "theme": "Switch between light and dark mode",
        "switch_lang": "Bahasa Melayu",
        "switch_short": "BM",
        "play_small": "Coming soon on",
        "play_big": "Google Play",
        "soon": "Soon",
        "play_aria": "MyBudgetly is coming soon on Google Play (not available yet)",
        "footer_about": "A private, offline-first budget app for Malaysians. Your money, your phone, your rules.",
        "footer_app": "App",
        "footer_legal": "Legal",
        "footer_help": "Help",
        "privacy": "Privacy Policy",
        "terms": "Terms & Conditions",
        "support": "Contact & Support",
        "faq": "FAQ",
        "copyright": f"© {YEAR} Owns Creative Studio, Malaysia. All rights reserved.",
        "trademark": "Google Play is a trademark of Google LLC. App Store is a service mark of Apple Inc.",
        "screens_note": "Screens show sample data.",
        "notfound_title": "Page not found",
        "notfound_body": "The page you were looking for does not exist or has moved.",
        "notfound_home": "Back to home",
    },
    "ms": {
        "lang_name": "Bahasa Melayu",
        "nav": [("", "Utama"), ("features/", "Ciri-ciri"), ("premium/", "Premium"), ("support/", "Bantuan")],
        "skip": "Langkau ke kandungan",
        "menu": "Menu",
        "theme": "Tukar antara mod cerah dan gelap",
        "switch_lang": "English",
        "switch_short": "EN",
        "play_small": "Akan datang di",
        "play_big": "Google Play",
        "soon": "Segera",
        "play_aria": "MyBudgetly akan datang di Google Play (belum tersedia)",
        "footer_about": "Aplikasi bajet peribadi yang mengutamakan privasi dan berfungsi tanpa internet. "
        "Wang anda, telefon anda, peraturan anda.",
        "footer_app": "Aplikasi",
        "footer_legal": "Undang-undang",
        "footer_help": "Bantuan",
        "privacy": "Dasar Privasi",
        "terms": "Terma & Syarat",
        "support": "Hubungi & Bantuan",
        "faq": "Soalan lazim",
        "copyright": f"© {YEAR} Owns Creative Studio, Malaysia. Hak cipta terpelihara.",
        "trademark": "Google Play ialah tanda dagangan Google LLC. App Store ialah tanda perkhidmatan Apple Inc.",
        "screens_note": "Paparan menunjukkan data contoh.",
        "notfound_title": "Halaman tidak dijumpai",
        "notfound_body": "Halaman yang anda cari tidak wujud atau telah dipindahkan.",
        "notfound_home": "Kembali ke laman utama",
    },
}


def play_badge(lang):
    t = T[lang]
    return (
        f'<span class="store-badge" role="img" aria-label="{escape(t["play_aria"])}">{icon("play")}'
        f'<span><small>{t["play_small"]}</small><strong>{t["play_big"]}</strong></span>'
        f'<em class="soon">{t["soon"]}</em></span>'
    )


def phone(rel, name, alt, eager=False, lazy=True, dark=None):
    """A phone mockup. [dark] names a dark-mode screenshot shown instead while the site is dark."""
    loading = 'fetchpriority="high"' if eager else ('loading="lazy"' if lazy else "")
    img = lambda n, cls: (  # noqa: E731
        f'<img{cls} src="{rel}assets/img/screens/{n}.webp" width="540" height="1170" '
        f'alt="{escape(alt)}" {loading} decoding="async">'
    )
    if dark:
        return f'<div class="phone">{img(name, " class=light-only")}{img(dark, " class=dark-only")}</div>'
    return f'<div class="phone">{img(name, "")}</div>'



# ---------------------------------------------------------------------------------------------
# Pages
# ---------------------------------------------------------------------------------------------


def home(lang, rel):
    if lang == "en":
        c = dict(
            title="MyBudgetly · Your Money. Your Future.",
            desc="MyBudgetly is a private, offline-first budget app for Malaysia. Track spending, plan budgets, "
            "pay bills on time and grow your savings. Your financial data never leaves your phone.",
            eyebrow="Personal finance, made in Malaysia",
            h1='Your Money.<br><span class="accent">Your Future.</span>',
            lead="MyBudgetly is a private, offline-first budget app. Track every ringgit, plan budgets that work, "
            "pay bills on time and grow your savings, with your financial data kept only on your phone.",
            explore="Explore features",
            note="Android first. iPhone version coming later. No account, no bank login.",
            hero_alt1="MyBudgetly home screen with total balance, this month’s income and spending",
            hero_alt2="MyBudgetly reports screen with income, spending and net for the last three months",
            trust=[
                ("offline", "Works fully offline"),
                ("lock", "AES-256 encrypted"),
                ("noaccount", "No account needed"),
                ("tag", "Pay once, no subscription"),
            ],
            intro_eyebrow="Why MyBudgetly",
            intro_h="Built for the way Malaysians manage money",
            intro_p="From your Maybank and Touch ’n Go to your ASB, Tabung Haji and EPF, MyBudgetly brings your "
            "whole money picture into one calm, beautiful app. In Bahasa Melayu or English, in ringgit or any "
            "of 24 currencies.",
            feats=[
                ("tx", "Income & expense tracking", "Add a transaction in seconds, with categories, notes and "
                 "receipt photos."),
                ("budget", "Budgets that keep you on track", "Monthly budgets with carry-over, a daily allowance "
                 "and an alert at 80%."),
                ("wallet", "Every wallet in one place", "Cash, bank accounts, e-wallets and credit cards, with "
                 "transfers between them."),
                ("bill", "Bills & recurring payments", "Never miss a due date. Reminders on your phone, and "
                 "one tap to record a payment."),
                ("goal", "Savings goals, ASB, TH & EPF", "Save towards goals and keep an eye on your ASB, "
                 "Tabung Haji and EPF balances."),
                ("scan", "Smart receipt scanner", "Snap a receipt and MyBudgetly reads the total, date and shop, "
                 "right on your phone."),
            ],
            all_features="See all features",
            gallery_eyebrow="A closer look",
            gallery_h="Designed to feel calm, clear and premium",
            gallery=[
                ("budgets", "Budgets", "Know what’s left, every day", "Budget screen with an overall budget and "
                 "category budgets"),
                ("wallets", "Wallets", "Cash, bank, e-wallet and card", "Wallets screen with balances for "
                 "cash, bank, e-wallet and credit card"),
                ("bills", "Bills", "Due dates at a glance", "Bills screen with upcoming bills and due dates"),
                ("savings", "Savings", "Goals and ASB / TH / EPF", "Savings screen with goals and progress"),
                ("scan", "Receipt scanner", "Total, date and shop read for you", "Receipt scan suggesting the "
                 "amount, date and shop"),
                ("cashflow", "Reports", "Cash flow and categories", "Reports screen with cash-flow chart and top "
                 "categories"),
                ("home-dark", "Dark mode", "Easy on the eyes at night", "Home screen in dark mode"),
            ],
            privacy_eyebrow="Privacy first",
            privacy_h="Your financial data stays on your phone",
            privacy_p="There is no MyBudgetly account and no MyBudgetly server. Everything you enter is stored on "
            "your phone in an encrypted database, and we never see it.",
            privacy_points=[
                "Encrypted database and encrypted receipt photos (AES-256)",
                "Optional PIN and fingerprint or face unlock, where your phone supports it",
                "Hide balances and block screenshots",
                "Password-protected backups that you keep, on your phone or your own Google Drive",
            ],
            privacy_link="Read our Privacy Policy",
            security_alt="Security settings with app lock, hide balances and block screenshots",
            premium_eyebrow="MyBudgetly Premium",
            premium_h="Pay once. Use it for life.",
            premium_p="Everything you need to manage your money is free. Premium removes ads and unlocks "
            "unlimited receipt scans, PDF reports and the debt freedom planner, with one payment through "
            "Google Play. No subscription, ever.",
            launch="Launch price",
            regular="Regular price",
            compare="Compare Free and Premium",
            stores_eyebrow="Download",
            stores_h="Coming soon",
            stores_p="MyBudgetly is getting ready for launch. It will be available first on Google Play for "
            "Android phones.",
            android_h="Android",
            android_p="Launching first on Google Play. The listing will be linked here as soon as it is live.",
            ios_h="iPhone",
            ios_p="An iPhone version for the Apple App Store is planned after the Android launch. It is not "
            "available yet.",
            ios_badge="App Store · coming later",
            cta_h="Questions before launch?",
            cta_p="Read the FAQ or write to us. We reply to every message.",
            cta_btn="Get support",
        )
    else:
        c = dict(
            title="MyBudgetly · Wang Anda. Masa Depan Anda.",
            desc="MyBudgetly ialah aplikasi bajet peribadi yang mengutamakan privasi dan berfungsi tanpa "
            "internet. Jejak perbelanjaan, rancang bajet, bayar bil tepat pada masanya dan kembangkan simpanan "
            "anda. Data kewangan anda tidak pernah keluar dari telefon anda.",
            eyebrow="Kewangan peribadi, dibuat di Malaysia",
            h1='Wang Anda.<br><span class="accent">Masa Depan Anda.</span>',
            lead="MyBudgetly ialah aplikasi bajet peribadi yang mengutamakan privasi dan berfungsi tanpa "
            "internet. Jejak setiap ringgit, rancang bajet yang berkesan, bayar bil tepat pada masanya dan "
            "kembangkan simpanan anda, dengan data kewangan anda disimpan hanya dalam telefon anda.",
            explore="Lihat ciri-ciri",
            note="Android dahulu. Versi iPhone akan datang kemudian. Tiada akaun, tiada log masuk bank.",
            hero_alt1="Skrin utama MyBudgetly dengan jumlah baki, pendapatan dan perbelanjaan bulan ini",
            hero_alt2="Skrin laporan MyBudgetly dengan pendapatan, perbelanjaan dan bersih",
            trust=[
                ("offline", "Berfungsi tanpa internet"),
                ("lock", "Disulitkan AES-256"),
                ("noaccount", "Tiada akaun diperlukan"),
                ("tag", "Bayar sekali, tiada langganan"),
            ],
            intro_eyebrow="Kenapa MyBudgetly",
            intro_h="Dibina mengikut cara rakyat Malaysia mengurus wang",
            intro_p="Daripada Maybank dan Touch ’n Go hingga ASB, Tabung Haji dan KWSP, MyBudgetly menghimpunkan "
            "gambaran kewangan anda dalam satu aplikasi yang tenang dan cantik. Dalam Bahasa Melayu atau "
            "English, dalam ringgit atau 24 mata wang lain.",
            feats=[
                ("tx", "Jejak pendapatan & perbelanjaan", "Tambah transaksi dalam beberapa saat, dengan kategori, "
                 "catatan dan foto resit."),
                ("budget", "Bajet yang memastikan anda di landasan", "Bajet bulanan dengan bawa ke hadapan, "
                 "elaun harian dan amaran pada 80%."),
                ("wallet", "Semua dompet di satu tempat", "Tunai, akaun bank, e-dompet dan kad kredit, dengan "
                 "pindahan antara satu sama lain."),
                ("bill", "Bil & bayaran berulang", "Jangan terlepas tarikh akhir. Peringatan dalam telefon, dan "
                 "satu ketikan untuk merekod bayaran."),
                ("goal", "Matlamat simpanan, ASB, TH & KWSP", "Menabung untuk matlamat dan pantau baki ASB, "
                 "Tabung Haji dan KWSP anda."),
                ("scan", "Pengimbas resit pintar", "Ambil gambar resit dan MyBudgetly membaca jumlah, tarikh dan "
                 "nama kedai, terus dalam telefon anda."),
            ],
            all_features="Lihat semua ciri",
            gallery_eyebrow="Lihat lebih dekat",
            gallery_h="Direka supaya tenang, jelas dan premium",
            gallery=[
                ("budgets", "Bajet", "Tahu baki anda setiap hari", "Skrin bajet dengan bajet keseluruhan dan "
                 "bajet kategori"),
                ("wallets", "Dompet", "Tunai, bank, e-dompet dan kad", "Skrin dompet dengan baki tunai, bank, "
                 "e-dompet dan kad kredit"),
                ("bills", "Bil", "Tarikh akhir sekilas pandang", "Skrin bil dengan bil akan datang"),
                ("savings", "Simpanan", "Matlamat dan ASB / TH / KWSP", "Skrin simpanan dengan matlamat"),
                ("scan", "Pengimbas resit", "Jumlah, tarikh dan kedai dibaca untuk anda", "Imbasan resit "
                 "mencadangkan jumlah, tarikh dan kedai"),
                ("reports-ms", "Laporan", "Aliran tunai dan kategori", "Skrin laporan dalam Bahasa Melayu"),
                ("home-dark", "Mod gelap", "Selesa dipandang pada waktu malam", "Skrin utama dalam mod gelap"),
            ],
            privacy_eyebrow="Privasi diutamakan",
            privacy_h="Data kewangan anda kekal dalam telefon anda",
            privacy_p="Tiada akaun MyBudgetly dan tiada pelayan MyBudgetly. Semua yang anda masukkan disimpan "
            "dalam telefon anda dalam pangkalan data yang disulitkan, dan kami tidak pernah melihatnya.",
            privacy_points=[
                "Pangkalan data dan foto resit disulitkan (AES-256)",
                "PIN serta buka kunci cap jari atau wajah pilihan, jika telefon anda menyokongnya",
                "Sembunyikan baki dan sekat tangkapan skrin",
                "Sandaran berkata laluan yang anda simpan sendiri, dalam telefon atau Google Drive anda",
            ],
            privacy_link="Baca Dasar Privasi kami",
            security_alt="Tetapan keselamatan dengan kunci aplikasi, sembunyi baki dan sekat tangkapan skrin",
            premium_eyebrow="MyBudgetly Premium",
            premium_h="Bayar sekali. Guna seumur hidup.",
            premium_p="Semua yang anda perlukan untuk mengurus wang adalah percuma. Premium membuang iklan dan "
            "membuka imbasan resit tanpa had, laporan PDF dan perancang bebas hutang, dengan satu bayaran "
            "melalui Google Play. Tiada langganan, selama-lamanya.",
            launch="Harga pelancaran",
            regular="Harga biasa",
            compare="Bandingkan Percuma dan Premium",
            stores_eyebrow="Muat turun",
            stores_h="Akan datang",
            stores_p="MyBudgetly sedang bersedia untuk dilancarkan. Ia akan tersedia dahulu di Google Play untuk "
            "telefon Android.",
            android_h="Android",
            android_p="Dilancarkan dahulu di Google Play. Pautan akan diletakkan di sini sebaik sahaja ia "
            "tersedia.",
            ios_h="iPhone",
            ios_p="Versi iPhone untuk Apple App Store dirancang selepas pelancaran Android. Ia belum tersedia.",
            ios_badge="App Store · akan datang",
            cta_h="Ada soalan sebelum pelancaran?",
            cta_p="Baca soalan lazim atau tulis kepada kami. Kami membalas setiap mesej.",
            cta_btn="Dapatkan bantuan",
        )
    t = T[lang]
    trust = "".join(f"<li>{icon(i)}{escape(s)}</li>" for i, s in c["trust"])
    cards = "".join(
        f'<a class="card reveal" href="{rel_lang(lang, rel)}features/#{i}"><div class="card-icon">{icon(i)}</div>'
        f"<h3>{escape(h)}</h3><p>{escape(p)}</p></a>"
        for i, h, p in c["feats"]
    )
    gallery = "".join(
        f'<figure class="reveal">{phone(rel, n, alt, lazy=False)}<figcaption>{escape(h)}<span>{escape(s)}</span>'
        f"</figcaption></figure>"
        for n, h, s, alt in c["gallery"]
    )
    points = "".join(f"<li>{escape(p)}</li>" for p in c["privacy_points"])
    hero2 = "reports" if lang == "en" else "reports-ms"
    hero1 = "home" if lang == "en" else "home-ms"
    L = rel_lang(lang, rel)
    body = f"""
<section class="hero">
  <div class="container hero-grid">
    <div>
      <p class="eyebrow">{c["eyebrow"]}</p>
      <h1>{c["h1"]}</h1>
      <p class="lead">{c["lead"]}</p>
      <div class="actions">{play_badge(lang)}<a class="btn btn-ghost" href="{L}features/">{c["explore"]}</a></div>
      <p class="hero-note">{c["note"]}</p>
    </div>
    <div class="hero-phones">
      {phone(rel, hero1, c["hero_alt1"], eager=True, dark="home-dark" if lang == "en" else None)}
      {phone(rel, hero2, c["hero_alt2"], eager=True, dark="reports-dark" if lang == "en" else None)}
    </div>
  </div>
</section>
<div class="trust"><div class="container"><ul>{trust}</ul></div></div>
<section>
  <div class="container">
    <div class="section-head center reveal">
      <p class="eyebrow">{c["intro_eyebrow"]}</p>
      <h2>{c["intro_h"]}</h2>
      <p class="lead">{c["intro_p"]}</p>
    </div>
    <div class="grid grid-3">{cards}</div>
    <p class="center" style="margin-top:36px"><a class="btn btn-primary" href="{L}features/">{c["all_features"]}</a></p>
  </div>
</section>
<section class="section-alt">
  <div class="container section-head center reveal">
    <p class="eyebrow">{c["gallery_eyebrow"]}</p>
    <h2>{c["gallery_h"]}</h2>
    <p class="muted small">{t["screens_note"]}</p>
  </div>
  <div class="gallery" tabindex="0" role="region" aria-label="{escape(c["gallery_h"])}">{gallery}</div>
  <p class="gallery-hint">{"Swipe or scroll sideways to see more →" if lang == "en" else "Leret ke tepi untuk melihat lagi →"}</p>
</section>
<section class="band">
  <div class="container feature-row">
    <div class="reveal">
      <p class="eyebrow">{c["privacy_eyebrow"]}</p>
      <h2>{c["privacy_h"]}</h2>
      <p class="lead">{c["privacy_p"]}</p>
      <ul class="ticks">{points}</ul>
      <p style="margin-top:24px"><a class="btn btn-ghost" href="{L}privacy/">{c["privacy_link"]}</a></p>
    </div>
    <div class="feature-media reveal">{phone(rel, "security", c["security_alt"])}</div>
  </div>
</section>
<section>
  <div class="container">
    <div class="price-grid">
      <div class="reveal">
        <p class="eyebrow">{c["premium_eyebrow"]}</p>
        <h2>{c["premium_h"]}</h2>
        <p class="lead">{c["premium_p"]}</p>
        <p style="margin-top:24px"><a class="btn btn-primary" href="{L}premium/">{c["compare"]}</a></p>
      </div>
      <div class="card price-card featured reveal">
        <span class="ribbon">{c["launch"]}</span>
        <div class="card-icon gold">{icon("star")}</div>
        <h3>MyBudgetly Premium</h3>
        <p class="price">{LAUNCH_PRICE} <small>{"one-time" if lang == "en" else "sekali bayar"}</small></p>
        <p class="price-was">{c["regular"]}: <s>{REGULAR_PRICE}</s></p>
        <ul class="ticks">{premium_ticks(lang)}</ul>
      </div>
    </div>
  </div>
</section>
<section class="section-alt" id="download">
  <div class="container">
    <div class="section-head center reveal">
      <p class="eyebrow">{c["stores_eyebrow"]}</p>
      <h2>{c["stores_h"]}</h2>
      <p class="lead">{c["stores_p"]}</p>
    </div>
    <div class="stores">
      <div class="card reveal"><div class="card-icon">{icon("play")}</div><h3>{c["android_h"]}</h3>
        <p>{c["android_p"]}</p>{play_badge(lang)}</div>
      <div class="card reveal"><div class="card-icon gold">{icon("phone")}</div><h3>{c["ios_h"]}</h3>
        <p>{c["ios_p"]}</p><span class="chips"><span>{c["ios_badge"]}</span></span></div>
    </div>
  </div>
</section>
<section class="cta">
  <div class="container reveal">
    <h2>{c["cta_h"]}</h2>
    <p class="lead" style="margin-inline:auto">{c["cta_p"]}</p>
    <div class="actions"><a class="btn btn-primary" href="{L}support/">{c["cta_btn"]}</a></div>
  </div>
</section>
"""
    return c["title"], c["desc"], body


def premium_ticks(lang):
    items = (
        ["No ads, anywhere in the app", "Unlimited receipt scans", "Unlimited PDF reports",
         "Debt freedom planner: snowball, avalanche or your own order, monthly recommendations and interest savings", "Restores on a new phone with the same Google account"]
        if lang == "en"
        else ["Tiada iklan di mana-mana dalam aplikasi", "Imbasan resit tanpa had", "Laporan PDF tanpa had",
              "Perancang bebas hutang: snowball, avalanche atau susunan sendiri, cadangan bulanan dan penjimatan faedah",
              "Dipulihkan pada telefon baharu dengan akaun Google yang sama"]
    )
    return "".join(f"<li>{escape(i)}</li>" for i in items)


def features(lang, rel):
    en = lang == "en"
    rows = [
        ("tx", ["home" if en else "home-ms"],
         "Income & expense tracking" if en else "Jejak pendapatan & perbelanjaan",
         "See where every ringgit goes. Your home screen shows your total balance, this month’s income and "
         "spending, and your latest transactions." if en else
         "Lihat ke mana setiap ringgit pergi. Skrin utama menunjukkan jumlah baki, pendapatan dan perbelanjaan "
         "bulan ini, serta transaksi terkini anda.",
         ["Add income or expenses in seconds, with a category, wallet, date and note",
          "Ready-made categories for Malaysian life, or create your own with icons and colours",
          "Attach receipt photos to any transaction",
          "Search and filter your full history"] if en else
         ["Tambah pendapatan atau perbelanjaan dalam beberapa saat, dengan kategori, dompet, tarikh dan catatan",
          "Kategori sedia ada untuk kehidupan di Malaysia, atau cipta sendiri dengan ikon dan warna",
          "Lampirkan foto resit pada mana-mana transaksi",
          "Cari dan tapis keseluruhan sejarah anda"], None),
        ("budget", ["budgets"],
         "Budgets" if en else "Bajet",
         "Set one overall monthly budget, budgets per category, or both. MyBudgetly tells you how much is left "
         "and how much you can spend each day." if en else
         "Tetapkan satu bajet bulanan keseluruhan, bajet bagi setiap kategori, atau kedua-duanya. MyBudgetly "
         "memberitahu baki anda dan berapa yang boleh dibelanjakan setiap hari.",
         ["Daily allowance for the rest of the month",
          "Optional carry-over of what you didn’t spend",
          "Clear warnings at 80% and when you go over"] if en else
         ["Elaun harian untuk baki bulan ini",
          "Pilihan untuk membawa ke hadapan baki yang tidak dibelanjakan",
          "Amaran jelas pada 80% dan apabila melebihi bajet"], None),
        ("wallet", ["wallets"],
         "Multiple wallets & transfers" if en else "Pelbagai dompet & pindahan",
         "Keep cash, bank accounts, e-wallets and credit cards apart, and see one total." if en else
         "Asingkan tunai, akaun bank, e-dompet dan kad kredit, dan lihat satu jumlah keseluruhan.",
         ["Opening balances, including money you owe",
          "Transfers between wallets that never count as spending",
          "Archive wallets you no longer use"] if en else
         ["Baki pembukaan, termasuk wang yang anda berhutang",
          "Pindahan antara dompet yang tidak dikira sebagai perbelanjaan",
          "Arkibkan dompet yang tidak digunakan lagi"], None),
        ("bill", ["bills"],
         "Bills & recurring payments" if en else "Bil & bayaran berulang",
         "Electricity, phone, rent, insurance, PTPTN: add them once and MyBudgetly reminds you before each "
         "due date." if en else
         "Elektrik, telefon, sewa, insurans, PTPTN: tambah sekali dan MyBudgetly mengingatkan anda sebelum "
         "setiap tarikh akhir.",
         ["Weekly, monthly or yearly schedules",
          "Recurring income such as your salary",
          "Reminders on your phone that never show amounts",
          "Nothing is ever paid automatically: one tap records a payment when you pay"] if en else
         ["Jadual mingguan, bulanan atau tahunan",
          "Pendapatan berulang seperti gaji anda",
          "Peringatan dalam telefon yang tidak pernah menunjukkan jumlah",
          "Tiada apa-apa dibayar secara automatik: satu ketikan merekod bayaran apabila anda membayar"], None),
        ("debt", ["debts"],
         "Debts & loans" if en else "Hutang & pinjaman",
         "Track what you owe and what others owe you: car loans, PTPTN, credit cards, or money lent to a "
         "friend." if en else
         "Jejak hutang anda dan hutang orang lain kepada anda: pinjaman kereta, PTPTN, kad kredit, atau wang "
         "yang dipinjamkan kepada kawan.",
         ["Repayments are recorded as transactions, so budgets and reports stay right",
          "Credit cards linked to their card wallet",
          "Flat-rate loan calculator",
          "Overdue and upcoming payments, progress and reminders before and after due dates",
          "Debt freedom planner (Premium): snowball, avalanche or your own order, what-if results and your "
          "estimated debt-free date"] if en else
         ["Bayaran balik direkod sebagai transaksi, jadi bajet dan laporan kekal tepat",
          "Kad kredit dipautkan kepada dompet kadnya",
          "Kalkulator pinjaman kadar rata",
          "Bayaran tertunggak dan akan datang, kemajuan serta peringatan sebelum dan selepas tarikh akhir",
          "Perancang bebas hutang (Premium): snowball, avalanche atau susunan sendiri, keputusan 'bagaimana "
          "jika' dan anggaran tarikh bebas hutang"],
         "planner"),
        ("goal", ["savings"],
         "Savings goals, ASB, Tabung Haji & EPF" if en else "Matlamat simpanan, ASB, Tabung Haji & KWSP",
         "Save towards a holiday, an emergency fund or a new phone, and see how much you need each month." if en
         else "Menabung untuk percutian, dana kecemasan atau telefon baharu, dan lihat berapa yang perlu "
         "disimpan setiap bulan.",
         ["Goals with target amounts and dates",
          "Move money into a goal straight from a wallet",
          "Record ASB, Tabung Haji and EPF balances and watch them grow",
          "These long-term accounts stay separate from your spending balance"] if en else
         ["Matlamat dengan jumlah dan tarikh sasaran",
          "Pindahkan wang ke matlamat terus dari dompet",
          "Rekod baki ASB, Tabung Haji dan KWSP dan lihat ia berkembang",
          "Akaun jangka panjang ini diasingkan daripada baki perbelanjaan anda"], None),
        ("chart", ["reports" if en else "reports-ms", "cashflow"],
         "Reports & analytics" if en else "Laporan & analisis",
         "Understand your money over any period, compared with the period before." if en else
         "Fahami kewangan anda bagi apa-apa tempoh, berbanding tempoh sebelumnya.",
         ["Income, spending and net, with charts",
          "Cash flow over time and top categories",
          "Tap a category to see every transaction in it",
          "Export to CSV for Excel or Google Sheets",
          "Professional PDF reports"] if en else
         ["Pendapatan, perbelanjaan dan bersih, dengan carta",
          "Aliran tunai dari semasa ke semasa dan kategori utama",
          "Ketik kategori untuk melihat setiap transaksinya",
          "Eksport ke CSV untuk Excel atau Google Sheets",
          "Laporan PDF profesional"], "pdf"),
        ("scan", ["scan"],
         "Smart receipt scanner" if en else "Pengimbas resit pintar",
         "Take a photo of a receipt and MyBudgetly suggests the total, the date and the shop name. Text "
         "recognition runs on your phone; the photo is not uploaded." if en else
         "Ambil foto resit dan MyBudgetly mencadangkan jumlah, tarikh dan nama kedai. Pengecaman teks berjalan "
         "dalam telefon anda; foto tidak dimuat naik.",
         ["You confirm every suggestion before it is used",
          "Receipt photos are stored encrypted on your phone",
          "Free: 5 scans a month, plus 3 more for each short ad you choose to watch",
          "Attaching photos without scanning is always free"] if en else
         ["Anda mengesahkan setiap cadangan sebelum ia digunakan",
          "Foto resit disimpan dalam keadaan disulitkan dalam telefon anda",
          "Percuma: 5 imbasan sebulan, tambah 3 lagi bagi setiap iklan pendek yang anda pilih untuk tonton",
          "Melampirkan foto tanpa imbasan sentiasa percuma"], "scans"),
        ("shield", ["security", "backup"],
         "Security & encrypted backup" if en else "Keselamatan & sandaran disulitkan",
         "Bank-grade encryption protects everything on your phone, and you decide where backups go." if en else
         "Penyulitan bertaraf bank melindungi semua data dalam telefon anda, dan anda yang menentukan ke mana "
         "sandaran pergi.",
         ["Encrypted database (AES-256) with a key kept in Android’s secure key storage",
          "PIN lock with fingerprint or face unlock (where your phone supports it)",
          "Hide balances and block screenshots and recent-apps previews",
          "Password-protected backup files (AES-256-GCM), saved to your phone or your own Google Drive",
          "Restore everything on a new phone"] if en else
         ["Pangkalan data disulitkan (AES-256) dengan kunci disimpan dalam storan kunci selamat Android",
          "Kunci PIN dengan buka kunci cap jari atau wajah (jika telefon anda menyokongnya)",
          "Sembunyikan baki dan sekat tangkapan skrin serta pratonton aplikasi terkini",
          "Fail sandaran berkata laluan (AES-256-GCM), disimpan dalam telefon atau Google Drive anda sendiri",
          "Pulihkan semuanya pada telefon baharu"], None),
    ]
    tag = {
        "planner": "Premium" if en else "Premium",
        "pdf": "PDF: Premium" if en else "PDF: Premium",
        "scans": "Unlimited: Premium" if en else "Tanpa had: Premium",
    }
    out = []
    for n, (key, shots, h, p, ticks, premium_key) in enumerate(rows):
        extra = f' <span class="tag">{tag[premium_key]}</span>' if premium_key else ""
        media = "".join(phone(rel, s, f"{h}: MyBudgetly screen") for s in shots)
        flip = " flip" if n % 2 else ""
        out.append(
            f'<div class="feature-row{flip}" id="{key}"><div class="reveal"><div class="card-icon">{icon(key)}</div>'
            f"<h2>{escape(h)}{extra}</h2><p class=\"lead\">{escape(p)}</p>"
            f'<ul class="ticks">{"".join(f"<li>{escape(x)}</li>" for x in ticks)}</ul></div>'
            f'<div class="feature-media reveal">{media}</div></div>'
        )
    currencies = (
        "MYR SGD BND IDR THB PHP VND CNY HKD TWD JPY KRW INR PKR BDT SAR AED USD EUR GBP AUD NZD CAD CHF".split()
    )
    chips = "".join(f"<span>{c}</span>" for c in currencies)
    if en:
        title, desc = "Features · MyBudgetly", (
            "Income and expense tracking, budgets, wallets, bills, debts, savings goals, ASB / Tabung Haji / "
            "EPF, reports, a smart receipt scanner, encryption and backup: everything in MyBudgetly."
        )
        head = ("Features", "Everything you need to take control of your money",
                "Simple enough for every day, powerful enough for your whole financial life. And it all works "
                "without an internet connection.")
        extra_h, extra_p = "Your language, your currency", (
            "MyBudgetly speaks Bahasa Melayu and English, has light and dark themes, and supports 24 "
            "currencies. Choose your country (or Global) for local savings types and number and date "
            "formats, and start your budget month on payday. Currencies without cents, such as the rupiah "
            "and yen, use whole amounts. Nothing is ever converted."
        )
        notes = ("PDF reports, unlimited receipt scans and the debt freedom planner are part of "
                 "MyBudgetly Premium. Everything else is free.")
    else:
        title, desc = "Ciri-ciri · MyBudgetly", (
            "Jejak pendapatan dan perbelanjaan, bajet, dompet, bil, hutang, matlamat simpanan, ASB / Tabung "
            "Haji / KWSP, laporan, pengimbas resit pintar, penyulitan dan sandaran: semuanya dalam MyBudgetly."
        )
        head = ("Ciri-ciri", "Semua yang anda perlukan untuk mengawal kewangan anda",
                "Cukup mudah untuk setiap hari, cukup berkuasa untuk seluruh kehidupan kewangan anda. Dan "
                "semuanya berfungsi tanpa sambungan internet.")
        extra_h, extra_p = "Bahasa anda, mata wang anda", (
            "MyBudgetly menyokong Bahasa Melayu dan English, tema cerah dan gelap, serta 24 mata wang. Pilih "
            "negara anda (atau Global) untuk jenis simpanan tempatan serta format nombor dan tarikh, dan mulakan "
            "bulan bajet pada hari gaji. Mata wang tanpa sen, seperti rupiah dan yen, menggunakan jumlah penuh. "
            "Tiada yang ditukar nilai."
        )
        notes = ("Laporan PDF, imbasan resit tanpa had dan perancang bebas hutang adalah sebahagian "
                 "daripada MyBudgetly Premium. Yang lain semuanya percuma.")
    body = f"""
<section class="page-hero">
  <div class="container section-head center">
    <p class="eyebrow">{head[0]}</p>
    <h1>{head[1]}</h1>
    <p class="lead">{head[2]}</p>
    <p class="muted small">{T[lang]["screens_note"]}</p>
  </div>
</section>
<section style="padding-top:0">
  <div class="container">{"".join(out)}</div>
</section>
<section class="section-alt" id="currency">
  <div class="container">
    <div class="feature-row">
      <div class="reveal"><div class="card-icon">{icon("globe")}</div><h2>{extra_h}</h2>
        <p class="lead">{extra_p}</p></div>
      <div class="reveal"><div class="chips">{chips}</div></div>
    </div>
    <div class="callout reveal" style="margin-top:48px"><p>{notes}
      <a href="{rel_lang(lang, rel)}premium/">{"Compare Free and Premium" if en else "Bandingkan Percuma dan Premium"}</a></p></div>
  </div>
</section>
"""
    return title, desc, body


def premium(lang, rel):
    en = lang == "en"
    Y, N = '<span class="yes">✓</span>', '<span class="no">—</span>'
    rows = [
        ("Income & expense tracking, categories" if en else "Jejak pendapatan & perbelanjaan, kategori", Y, Y),
        ("Budgets, wallets and transfers" if en else "Bajet, dompet dan pindahan", Y, Y),
        ("Bills, recurring income and reminders" if en else "Bil, pendapatan berulang dan peringatan", Y, Y),
        ("Debts, loans and credit cards" if en else "Hutang, pinjaman dan kad kredit", Y, Y),
        ("Savings goals, long-term savings (ASB / Tabung Haji / EPF in Malaysia)" if en else
         "Matlamat simpanan, simpanan jangka panjang (ASB / Tabung Haji / KWSP di Malaysia)", Y, Y),
        ("Reports, charts and search" if en else "Laporan, carta dan carian", Y, Y),
        ("Smart insights, worked out on your phone" if en else "Cerapan pintar, dikira dalam telefon anda", Y, Y),
        ("Cash-flow forecast and health score" if en else "Ramalan aliran tunai dan skor kesihatan", Y, Y),
        ("Net worth with assets you value yourself" if en else "Nilai bersih dengan aset yang anda nilai sendiri", Y, Y),
        ("Optional Islamic finance and zakat" if en else "Kewangan Islam dan zakat (pilihan)", Y, Y),
        ("CSV export" if en else "Eksport CSV", Y, Y),
        ("Receipt photos" if en else "Foto resit", Y, Y),
        ("App lock, encryption and encrypted backup" if en else "Kunci aplikasi, penyulitan dan sandaran disulitkan",
         Y, Y),
        ("24 currencies, 29 countries, Bahasa Melayu & English, dark mode" if en else
         "24 mata wang, 29 negara, Bahasa Melayu & English, mod gelap", Y, Y),
        ("Receipt scanning" if en else "Imbasan resit",
         "5 a month<br><span class=\"muted small\">+3 per rewarded ad</span>" if en else
         "5 sebulan<br><span class=\"muted small\">+3 bagi setiap iklan berganjaran</span>",
         "Unlimited" if en else "Tanpa had"),
        ("PDF reports" if en else "Laporan PDF",
         "1 per rewarded ad" if en else "1 bagi setiap iklan berganjaran", "Unlimited" if en else "Tanpa had"),
        ("Debt freedom planner" if en else "Perancang bebas hutang", N, Y),
        ("Ads" if en else "Iklan",
         "Banner at the end of Home and Reports" if en else "Sepanduk di hujung skrin Utama dan Laporan",
         "None" if en else "Tiada"),
    ]
    table = "".join(f"<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>" for a, b, c in rows)
    if en:
        title = "Premium · MyBudgetly"
        desc = (f"MyBudgetly Premium is a one-time lifetime purchase: {LAUNCH_PRICE} at launch "
                f"(regular {REGULAR_PRICE}). No ads, unlimited receipt scans, PDF reports and the debt freedom planner. "
                "No subscription.")
        t = dict(
            eyebrow="Premium", h1="Pay once. Yours for life.",
            lead="MyBudgetly is free to use for everything that matters. If you want no ads and the extra power "
            "tools, Premium is a single payment, not a subscription.",
            free_h="Free", free_price="RM0", free_note="Free forever",
            free_items=["Every core feature: budgets, wallets, bills, debts, savings, reports",
                        "CSV export, app lock, encryption and backup",
                        "5 receipt scans a month", "Small banner ads on Home and Reports"],
            prem_h="Premium", one="one-time", ribbon="Launch price", regular="Regular price",
            launch_note=f"The launch price of {LAUNCH_PRICE} is for a limited time. After launch the price "
            f"returns to {REGULAR_PRICE}.",
            compare_h="Free vs Premium", feature="Feature",
            how_h="How buying works",
            how=[
                "Open MyBudgetly and go to <strong>Settings → MyBudgetly Premium</strong>.",
                "Tap <strong>Get Premium</strong>. Google Play shows the price in your currency and handles the "
                "payment.",
                "Premium unlocks straight away, for as long as you use the same Google account.",
            ],
            facts_h="Good to know",
            facts=[
                ("No subscription", "One payment. Nothing renews and nothing is charged again."),
                ("Bought only through Google Play", "There is no other way to buy Premium: no website checkout, "
                 "no bank transfer and no third-party seller. We never see your card details."),
                ("Moves with your Google account", "On a new phone, tap <strong>Restore purchase</strong> in "
                 "Settings → MyBudgetly Premium with the same Google account."),
                ("Price shown in the store is final", "Google Play shows the exact price, including any "
                 "applicable tax, before you pay. Prices may differ in other countries and currencies."),
            ],
            rewarded_h="Watch an ad instead",
            rewarded_p="On the free version you can choose to watch a short rewarded ad to get 3 extra receipt "
            "scans for the month, or to export one PDF report. Ads are only shown when you tap "
            "<strong>Watch an ad</strong>, and the reward is given when the ad finishes.",
        )
    else:
        title = "Premium · MyBudgetly"
        desc = (f"MyBudgetly Premium ialah pembelian seumur hidup sekali bayar: {LAUNCH_PRICE} semasa pelancaran "
                f"(harga biasa {REGULAR_PRICE}). Tiada iklan, imbasan resit tanpa had, laporan PDF dan perancang "
                "bebas hutang. Tiada langganan.")
        t = dict(
            eyebrow="Premium", h1="Bayar sekali. Milik anda seumur hidup.",
            lead="MyBudgetly percuma untuk semua perkara penting. Jika anda mahu tanpa iklan dan alat tambahan, "
            "Premium ialah satu bayaran, bukan langganan.",
            free_h="Percuma", free_price="RM0", free_note="Percuma selama-lamanya",
            free_items=["Semua ciri teras: bajet, dompet, bil, hutang, simpanan, laporan",
                        "Eksport CSV, kunci aplikasi, penyulitan dan sandaran",
                        "5 imbasan resit sebulan", "Iklan sepanduk kecil di skrin Utama dan Laporan"],
            prem_h="Premium", one="sekali bayar", ribbon="Harga pelancaran", regular="Harga biasa",
            launch_note=f"Harga pelancaran {LAUNCH_PRICE} adalah untuk tempoh terhad. Selepas itu harga kembali "
            f"kepada {REGULAR_PRICE}.",
            compare_h="Percuma vs Premium", feature="Ciri",
            how_h="Cara membeli",
            how=[
                "Buka MyBudgetly dan pergi ke <strong>Tetapan → MyBudgetly Premium</strong>.",
                "Ketik <strong>Dapatkan Premium</strong>. Google Play menunjukkan harga dalam mata wang anda dan "
                "mengendalikan bayaran.",
                "Premium dibuka serta-merta, selagi anda menggunakan akaun Google yang sama.",
            ],
            facts_h="Perlu tahu",
            facts=[
                ("Tiada langganan", "Satu bayaran. Tiada pembaharuan dan tiada caj lagi."),
                ("Dibeli hanya melalui Google Play", "Tiada cara lain untuk membeli Premium: tiada pembayaran di "
                 "laman web, tiada pindahan bank dan tiada penjual pihak ketiga. Kami tidak pernah melihat "
                 "butiran kad anda."),
                ("Ikut akaun Google anda", "Pada telefon baharu, ketik <strong>Pulihkan pembelian</strong> di "
                 "Tetapan → MyBudgetly Premium dengan akaun Google yang sama."),
                ("Harga di kedai ialah harga muktamad", "Google Play menunjukkan harga tepat, termasuk cukai yang "
                 "berkenaan, sebelum anda membayar. Harga mungkin berbeza di negara dan mata wang lain."),
            ],
            rewarded_h="Tonton iklan sebagai ganti",
            rewarded_p="Dalam versi percuma, anda boleh memilih untuk menonton iklan berganjaran yang pendek "
            "untuk mendapat 3 imbasan resit tambahan bagi bulan itu, atau untuk mengeksport satu laporan PDF. "
            "Iklan hanya dipaparkan apabila anda mengetik <strong>Tonton iklan</strong>, dan ganjaran diberikan "
            "apabila iklan tamat.",
        )
    free_items = "".join(f"<li>{escape(i)}</li>" for i in t["free_items"])
    how = "".join(f"<li>{i}</li>" for i in t["how"])
    facts = "".join(
        f'<div class="card reveal"><h3>{h}</h3><p>{p}</p></div>' for h, p in t["facts"]
    )
    body = f"""
<section class="page-hero">
  <div class="container section-head center">
    <p class="eyebrow">{t["eyebrow"]}</p>
    <h1>{t["h1"]}</h1>
    <p class="lead">{t["lead"]}</p>
  </div>
  <div class="container price-grid">
    <div class="card price-card reveal">
      <div class="card-icon">{icon("tx")}</div>
      <h3>{t["free_h"]}</h3>
      <p class="price">{t["free_price"]}</p>
      <p class="price-was">{t["free_note"]}</p>
      <ul class="ticks">{free_items}</ul>
    </div>
    <div class="card price-card featured reveal">
      <span class="ribbon">{t["ribbon"]}</span>
      <div class="card-icon gold">{icon("star")}</div>
      <h3>{t["prem_h"]}</h3>
      <p class="price">{LAUNCH_PRICE} <small>{t["one"]}</small></p>
      <p class="price-was">{t["regular"]}: <s>{REGULAR_PRICE}</s></p>
      <ul class="ticks">{premium_ticks(lang)}</ul>
      <div style="margin-top:18px">{play_badge(lang)}</div>
    </div>
  </div>
  <p class="container center muted small" style="margin-top:22px">{t["launch_note"]}</p>
</section>
<section class="section-alt">
  <div class="container">
    <div class="section-head center reveal"><h2>{t["compare_h"]}</h2></div>
    <div class="table-wrap reveal">
      <table class="compare">
        <thead><tr><th scope="col">{t["feature"]}</th><th scope="col">{t["free_h"]}</th><th scope="col">{t["prem_h"]}</th></tr></thead>
        <tbody>{table}</tbody>
      </table>
    </div>
  </div>
</section>
<section>
  <div class="container feature-row">
    <div class="reveal">
      <h2>{t["how_h"]}</h2>
      <ol class="steps" style="margin-top:24px">{how}</ol>
      <div class="callout"><p><strong>{t["rewarded_h"]}.</strong> {t["rewarded_p"]}</p></div>
    </div>
    <div class="feature-media reveal">{phone(rel, "premium", "MyBudgetly Premium screen")}</div>
  </div>
</section>
<section class="section-alt">
  <div class="container">
    <div class="section-head center reveal"><h2>{t["facts_h"]}</h2></div>
    <div class="grid grid-2">{facts}</div>
  </div>
</section>
"""
    return title, desc, body


# ---------------------------------------------------------------------------------------------
# Legal pages (prose). Headings get ids for the table of contents.
# ---------------------------------------------------------------------------------------------


def prose_page(lang, title_h1, eyebrow, intro, sections, extra_top=""):
    toc = "".join(f'<li><a href="#{sid}">{escape(h)}</a></li>' for sid, h, _ in sections)
    content = "".join(f'<h2 id="{sid}">{escape(h)}</h2>{html}' for sid, h, html in sections)
    on = "On this page" if lang == "en" else "Dalam halaman ini"
    return f"""
<section class="page-hero">
  <div class="container prose">
    <p class="eyebrow">{eyebrow}</p>
    <h1>{title_h1}</h1>
    {intro}
  </div>
</section>
<section style="padding-top:0">
  <div class="container prose">
    {extra_top}
    <nav class="toc" aria-label="{on}"><strong>{on}</strong><ul>{toc}</ul></nav>
    {content}
  </div>
</section>
"""


def privacy(lang, rel):
    L = rel_lang(lang, rel)
    if lang == "en":
        intro = (
            f'<p class="lead">This policy explains what MyBudgetly does with your information. In short: your '
            f"financial data stays on your phone, and we never receive it.</p>"
            f'<p class="muted small">Effective date: {EFFECTIVE["en"]} · App: MyBudgetly for Android '
            f"(<code>com.ownscreative.mybudgetly</code>) · Developer: Owns Creative Studio, Malaysia · Contact: "
            f'<a href="mailto:{EMAIL}">{EMAIL}</a></p>'
        )
        S = [
            ("summary", "Summary", """
<div class="callout"><ul>
<li><strong>Your financial data never leaves your phone</strong> unless you export or back it up yourself.
There is no MyBudgetly account and no MyBudgetly server.</li>
<li>Data on your phone is <strong>encrypted</strong> (AES-256), receipt photos included.</li>
<li>The <strong>free version shows ads from Google AdMob</strong>, which collects device and usage information as
described below. <strong>Premium removes all ads.</strong></li>
<li>Purchases are handled by <strong>Google Play</strong>. We never see your payment details.</li>
<li>We do not sell personal data, and we do not use analytics or crash-reporting services of our own.</li>
</ul></div>
<p>This policy is written to meet Malaysia’s Personal Data Protection Act 2010 (PDPA), the Google Play Developer
Program Policies, and, where they apply to you, the EU and UK GDPR and US state privacy laws.</p>"""),
            ("on-device", "1. Information that stays on your phone", """
<p>Everything you enter in MyBudgetly is stored only on your phone: transactions, amounts, categories, notes,
wallets, budgets, bills, debts, savings goals, long-term savings balances (such as ASB, Tabung Haji or EPF),
assets and liabilities you value yourself (such as property, vehicles or gold; prices are never looked up),
your name, your settings (including the country and number format you choose) and receipt photos. Your country is
used only on your phone, to choose local options and formats; it is never sent anywhere. Insights (unusual
spending, repeating payments, budget ideas), the cash-flow forecast and the health score are worked out on your
phone from your own records; no AI service or server is involved. If you turn on Islamic finance (it is off by
default), the zakat nisab, gold price and zakat date are what you type in and stay on your phone; turning it on
is a setting, not a question about your religion.</p>
<ul>
<li>It is kept in an <strong>encrypted database</strong> (SQLCipher, AES-256). Receipt photos are encrypted
separately (AES-256-GCM). The keys are random and are protected by Android’s secure key storage (Keystore).</li>
<li>MyBudgetly’s own code makes <strong>no network requests</strong>. The app works fully offline.</li>
<li><strong>Android cloud backup and device-to-device transfer are turned off</strong> for the app’s data, so it
is not copied to Google’s backup service.</li>
<li>An optional <strong>PIN</strong> is stored only as a salted hash (PBKDF2), never as the PIN itself.
Fingerprint and face unlock use Android’s biometric system; MyBudgetly never receives your fingerprint or
face data.</li>
</ul>
<p>We (Owns Creative Studio) have <strong>no access</strong> to this information. We cannot see it, recover it
or delete it for you, and we never sell or share it.</p>"""),
            ("receipts", "2. Receipt photos and scanning", """
<p>When you attach a receipt, Android’s own camera or photo picker gives MyBudgetly only the photo you choose;
the app does not have camera or storage permissions. The photo is encrypted and saved inside the app.</p>
<p>When you scan a receipt, text recognition runs <strong>on your phone</strong> using Google ML Kit (on-device
text recognition). A temporary decrypted copy is made for the scan and deleted straight after. The photo and the
text read from it are <strong>not uploaded</strong> and are not sent to us or to Google. MyBudgetly suggests an
amount, date and shop name, and uses them only if you confirm.</p>
<p>Google ML Kit may send Google limited information about the library itself, such as performance, usage and
diagnostic data (for example the device model, app version and how long recognition took), to maintain and
improve it. This never includes your photos or the text in them. See
<a href="https://developers.google.com/ml-kit/terms" rel="noopener">ML Kit Terms</a>.</p>"""),
            ("ads", "3. Ads in the free version (Google AdMob)", """
<p>The free version shows ads from <strong>Google AdMob</strong>: a banner at the end of the Home and Reports
screens, and short <strong>rewarded ads</strong> only when you tap “Watch an ad” to get extra receipt scans or a
PDF report. Ads are never shown on screens where you enter data. Premium users see no ads and the ad SDK is not
started for them.</p>
<p>To show, measure and protect ads, Google (as the ad provider) may collect and process:</p>
<ul>
<li>your device’s <strong>advertising ID</strong> (and, on newer Android versions, Privacy Sandbox ad services
signals) and other device identifiers;</li>
<li>your <strong>IP address</strong>, which can indicate your approximate location;</li>
<li>information about your device, operating system and the app, and your <strong>interactions with ads</strong>
(views and taps);</li>
<li><strong>diagnostic and crash information</strong> about the ad library (for example start-up time and
errors).</li>
</ul>
<p>Google uses this for advertising, measurement (analytics) and fraud prevention. Data is sent encrypted in
transit (TLS). <strong>MyBudgetly never gives Google any of your financial data</strong>: ads are requested
without amounts, notes, categories or names. Learn how Google uses information from apps that use its services:
<a href="https://policies.google.com/technologies/partner-sites" rel="noopener">How Google uses information from
sites or apps that use our services</a>.</p>"""),
            ("consent", "4. Your ad privacy choices and consent", """
<p>Before any ad is requested, MyBudgetly asks Google’s <strong>User Messaging Platform (UMP)</strong> whether
consent is needed where you live. Where the law requires it, for example in the European Economic Area, the
United Kingdom and Switzerland, Google’s consent message asks for your choice first, and ads are only requested
if Google confirms that they may be. Where US state privacy laws apply, Google’s message lets you opt out of the
sale or sharing of personal information for targeted advertising.</p>
<p>Where these choices apply to you, you can change them at any time in <strong>Settings → Ad privacy
choices</strong>. You can also reset or delete your advertising ID in your phone’s settings (usually
Settings → Google → Ads, or Settings → Privacy → Ads), and you can remove all ads by buying Premium.</p>"""),
            ("purchases", "5. Purchases (Google Play Billing)", """
<p>MyBudgetly Premium is a one-time purchase made through <strong>Google Play</strong>. Google processes the
payment under its own terms and privacy policy; we never see your card or bank details. The app asks Google Play
whether your Google account owns Premium and remembers the answer, encrypted, on your phone. Google may share
order information with us (such as an order number, date, price and country) for accounting, refunds and support,
as it does for every Play developer. See the
<a href="https://policies.google.com/privacy" rel="noopener">Google Privacy Policy</a>.</p>"""),
            ("exports", "6. Backups and exports", """
<p>Backups and exports (backup files, CSV and PDF reports) are created only when you ask, and go only where you
send them through Android’s save dialog or share sheet, for example your phone’s storage, your own Google Drive or
email. MyBudgetly never uploads them itself.</p>
<ul>
<li><strong>Backup files</strong> are encrypted with a password you choose (AES-256-GCM, key derived with
PBKDF2). Without that password nobody, including us, can open them. You choose whether to include receipt
photos.</li>
<li><strong>CSV and PDF files are not encrypted.</strong> Treat them like any document containing your financial
information.</li>
<li>Once a file leaves the app, the service you send it to (such as Google Drive) handles it under its own
policies.</li>
</ul>"""),
            ("notifications", "7. Reminders", """
<p>Bill and debt reminders are notifications scheduled on your phone. They never show amounts, and debt names
appear only if you turn that on. No reminder information is sent anywhere.</p>"""),
            ("permissions", "8. Permissions the app uses", """
<table>
<thead><tr><th>Permission</th><th>Why</th></tr></thead>
<tbody>
<tr><td>Internet, network state</td><td>Ads (free version) and Google Play purchases only</td></tr>
<tr><td>Advertising ID, ad services (AD_ID, Privacy Sandbox)</td><td>Ads (free version)</td></tr>
<tr><td>Google Play billing</td><td>Buying and restoring Premium</td></tr>
<tr><td>Notifications, run at start-up, vibrate</td><td>Bill and debt reminders, including after the phone restarts</td></tr>
<tr><td>Biometric / fingerprint</td><td>Optional fingerprint or face unlock of the app lock</td></tr>
<tr><td>Wake lock, foreground service</td><td>Added by Google’s ad library for its background tasks</td></tr>
</tbody></table>
<p>MyBudgetly does not request camera, location, contacts, microphone, SMS or storage permissions.</p>"""),
            ("sharing", "9. Who receives data", """
<p>We do not receive, sell or share your financial data. The only third parties that receive any information
from the app are <strong>Google</strong>, as described above (AdMob and UMP for ads in the free version, Google
Play for purchases, ML Kit for library diagnostics). Google may process this information in countries outside
Malaysia under its own safeguards.</p>"""),
            ("retention", "10. Keeping and deleting your data", """
<ul>
<li><strong>In the app:</strong> Settings → Delete all data permanently erases your transactions, wallets,
budgets, bills, debts, savings, receipt photos, profile, settings and app lock from this phone. You can delete
just receipt photos in Settings → Receipt photos. Uninstalling the app also removes all of its data.</li>
<li><strong>Backup and export files</strong> you created are under your control; delete them wherever you saved
them.</li>
<li><strong>Restoring a backup</strong> replaces everything in the app on that phone with the backup’s
contents.</li>
<li><strong>Ad data</strong> is kept by Google under its own retention policies. You can reset your advertising
ID or delete it in your phone’s settings.</li>
<li>Because we hold no personal data on our own systems, there is nothing for us to delete for you. If you email
us, we keep your message only as long as needed to answer it and then delete it.</li>
</ul>"""),
            ("rights", "11. Your rights", """
<p>Under the PDPA (and the GDPR or US state laws where they apply), you may ask to access, correct or delete
personal data, object to or limit its processing, and withdraw consent. Your financial data is under your own
control on your phone. For data processed by Google for ads, use Ad privacy choices in the app, your advertising
ID settings, or Google’s tools at <a href="https://myadcenter.google.com" rel="noopener">My Ad Center</a>. You
are welcome to contact us at <a href="mailto:{email}">{email}</a> with any question; you may also complain to
your data protection authority.</p>""".replace("{email}", EMAIL)),
            ("children", "12. Children", """
<p>MyBudgetly is a personal finance app intended for adults and is not directed at children under 13. We do not
knowingly collect information from children. If you believe a child has used the app in a way that concerns you,
contact us.</p>"""),
            ("security", "13. Security", """
<p>Your data is encrypted on the phone with keys kept in Android’s secure key storage. You can add a PIN with
fingerprint or face unlock, hide balances and block screenshots. No method is perfectly secure: keep your phone’s
screen lock on, keep your backup password safe, and make backups regularly.</p>"""),
            ("website", "14. This website", """
<p>This website is hosted on GitHub Pages. It uses no cookies, no analytics and no third-party scripts or fonts.
Your light or dark theme choice is saved only in your browser’s local storage. GitHub, as the host, may log
technical information such as your IP address for security purposes; see the
<a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement" rel="noopener">GitHub
Privacy Statement</a>.</p>"""),
            ("changes", "15. Changes to this policy", """
<p>If anything changes we will update this page and its effective date, and mention important changes in the
app’s release notes.</p>"""),
            ("contact", "16. Contact", f"""
<p>Owns Creative Studio, Malaysia<br>Email: <a href="mailto:{EMAIL}">{EMAIL}</a><br>
More help: <a href="{L}support/">Contact &amp; Support</a></p>"""),
        ]
        return ("Privacy Policy · MyBudgetly",
                "How MyBudgetly handles your information: financial data stays encrypted on your phone; the free "
                "version shows Google AdMob ads; purchases go through Google Play.",
                prose_page(lang, "Privacy Policy", "Legal", intro, S))
    intro = (
        f'<p class="lead">Dasar ini menerangkan apa yang MyBudgetly lakukan dengan maklumat anda. Ringkasnya: '
        f"data kewangan anda kekal dalam telefon anda, dan kami tidak pernah menerimanya.</p>"
        f'<p class="muted small">Tarikh berkuat kuasa: {EFFECTIVE["ms"]} · Aplikasi: MyBudgetly untuk Android '
        f"(<code>com.ownscreative.mybudgetly</code>) · Pembangun: Owns Creative Studio, Malaysia · Hubungi: "
        f'<a href="mailto:{EMAIL}">{EMAIL}</a></p>'
    )
    S = [
        ("summary", "Ringkasan", """
<div class="callout"><ul>
<li><strong>Data kewangan anda tidak pernah keluar dari telefon anda</strong> kecuali jika anda sendiri
mengeksport atau membuat sandaran. Tiada akaun MyBudgetly dan tiada pelayan MyBudgetly.</li>
<li>Data dalam telefon anda <strong>disulitkan</strong> (AES-256), termasuk foto resit.</li>
<li><strong>Versi percuma memaparkan iklan daripada Google AdMob</strong>, yang mengumpul maklumat peranti dan
penggunaan seperti diterangkan di bawah. <strong>Premium membuang semua iklan.</strong></li>
<li>Pembelian dikendalikan oleh <strong>Google Play</strong>. Kami tidak pernah melihat butiran pembayaran
anda.</li>
<li>Kami tidak menjual data peribadi, dan kami tidak menggunakan perkhidmatan analitik atau laporan ranap kami
sendiri.</li>
</ul></div>
<p>Dasar ini ditulis untuk mematuhi Akta Perlindungan Data Peribadi 2010 (PDPA) Malaysia, Dasar Program
Pembangun Google Play, dan, jika terpakai kepada anda, GDPR EU dan UK serta undang-undang privasi negeri di
Amerika Syarikat.</p>"""),
        ("on-device", "1. Maklumat yang kekal dalam telefon anda", """
<p>Semua yang anda masukkan dalam MyBudgetly disimpan hanya dalam telefon anda: transaksi, jumlah, kategori,
catatan, dompet, bajet, bil, hutang, matlamat simpanan, baki simpanan jangka panjang (seperti ASB, Tabung Haji
atau KWSP), aset dan liabiliti yang anda nilai sendiri (seperti hartanah, kenderaan atau emas; harga tidak pernah
dicari), nama anda, tetapan (termasuk negara dan format nombor yang anda pilih) dan foto resit. Negara anda
digunakan hanya dalam telefon anda, untuk memilih pilihan dan format tempatan; ia tidak pernah dihantar ke
mana-mana. Cerapan (perbelanjaan luar biasa, bayaran berulang, cadangan bajet), ramalan aliran tunai dan skor
kesihatan dikira dalam telefon anda daripada rekod anda sendiri; tiada perkhidmatan AI atau pelayan terlibat.
Jika anda menghidupkan kewangan Islam (ia dimatikan secara lalai), nisab zakat, harga emas dan tarikh zakat ialah
apa yang anda taip dan kekal dalam telefon anda; menghidupkannya ialah tetapan, bukan soalan tentang agama anda.</p>
<ul>
<li>Ia disimpan dalam <strong>pangkalan data yang disulitkan</strong> (SQLCipher, AES-256). Foto resit
disulitkan secara berasingan (AES-256-GCM). Kunci adalah rawak dan dilindungi oleh storan kunci selamat Android
(Keystore).</li>
<li>Kod MyBudgetly sendiri <strong>tidak membuat sebarang permintaan rangkaian</strong>. Aplikasi berfungsi
sepenuhnya tanpa internet.</li>
<li><strong>Sandaran awan Android dan pemindahan antara peranti dimatikan</strong> untuk data aplikasi, jadi ia
tidak disalin ke perkhidmatan sandaran Google.</li>
<li><strong>PIN</strong> pilihan disimpan hanya sebagai cincangan bergaram (PBKDF2), bukan PIN itu sendiri.
Buka kunci cap jari dan wajah menggunakan sistem biometrik Android; MyBudgetly tidak pernah menerima data cap
jari atau wajah anda.</li>
</ul>
<p>Kami (Owns Creative Studio) <strong>tidak mempunyai akses</strong> kepada maklumat ini. Kami tidak dapat
melihat, memulihkan atau memadamnya untuk anda, dan kami tidak pernah menjual atau berkongsinya.</p>"""),
        ("receipts", "2. Foto resit dan imbasan", """
<p>Apabila anda melampirkan resit, kamera atau pemilih foto Android sendiri hanya memberikan foto yang anda
pilih kepada MyBudgetly; aplikasi tidak mempunyai kebenaran kamera atau storan. Foto disulitkan dan disimpan
dalam aplikasi.</p>
<p>Apabila anda mengimbas resit, pengecaman teks berjalan <strong>dalam telefon anda</strong> menggunakan Google
ML Kit (pengecaman teks dalam peranti). Salinan sementara yang dinyahsulit dibuat untuk imbasan dan dipadam
sejurus selepas itu. Foto dan teks yang dibaca daripadanya <strong>tidak dimuat naik</strong> dan tidak dihantar
kepada kami atau Google. MyBudgetly mencadangkan jumlah, tarikh dan nama kedai, dan hanya menggunakannya jika
anda mengesahkan.</p>
<p>Google ML Kit mungkin menghantar kepada Google maklumat terhad tentang perpustakaan itu sendiri, seperti data
prestasi, penggunaan dan diagnostik (contohnya model peranti, versi aplikasi dan tempoh pengecaman), untuk
menyelenggara dan menambah baiknya. Ini tidak pernah termasuk foto anda atau teks di dalamnya. Lihat
<a href="https://developers.google.com/ml-kit/terms" rel="noopener">Terma ML Kit</a>.</p>"""),
        ("ads", "3. Iklan dalam versi percuma (Google AdMob)", """
<p>Versi percuma memaparkan iklan daripada <strong>Google AdMob</strong>: sepanduk di hujung skrin Utama dan
Laporan, dan <strong>iklan berganjaran</strong> pendek hanya apabila anda mengetik “Tonton iklan” untuk mendapat
imbasan resit tambahan atau laporan PDF. Iklan tidak pernah dipaparkan pada skrin tempat anda memasukkan data.
Pengguna Premium tidak melihat iklan dan SDK iklan tidak dimulakan untuk mereka.</p>
<p>Untuk memaparkan, mengukur dan melindungi iklan, Google (sebagai penyedia iklan) mungkin mengumpul dan
memproses:</p>
<ul>
<li><strong>ID pengiklanan</strong> peranti anda (dan, pada versi Android yang lebih baharu, isyarat perkhidmatan
iklan Privacy Sandbox) serta pengecam peranti lain;</li>
<li><strong>alamat IP</strong> anda, yang boleh menunjukkan lokasi anggaran anda;</li>
<li>maklumat tentang peranti, sistem pengendalian dan aplikasi, serta <strong>interaksi anda dengan
iklan</strong> (paparan dan ketikan);</li>
<li><strong>maklumat diagnostik dan ranap</strong> tentang perpustakaan iklan (contohnya masa permulaan dan
ralat).</li>
</ul>
<p>Google menggunakan maklumat ini untuk pengiklanan, pengukuran (analitik) dan pencegahan penipuan. Data
dihantar secara disulitkan (TLS). <strong>MyBudgetly tidak pernah memberikan sebarang data kewangan anda kepada
Google</strong>: iklan diminta tanpa jumlah, catatan, kategori atau nama. Ketahui cara Google menggunakan
maklumat: <a href="https://policies.google.com/technologies/partner-sites" rel="noopener">Cara Google
menggunakan maklumat daripada tapak atau apl yang menggunakan perkhidmatan kami</a>.</p>"""),
        ("consent", "4. Pilihan privasi iklan dan persetujuan", """
<p>Sebelum sebarang iklan diminta, MyBudgetly bertanya kepada <strong>User Messaging Platform (UMP)</strong>
Google sama ada persetujuan diperlukan di tempat anda tinggal. Jika undang-undang memerlukannya, contohnya di
Kawasan Ekonomi Eropah, United Kingdom dan Switzerland, mesej persetujuan Google meminta pilihan anda dahulu, dan
iklan hanya diminta jika Google mengesahkan ia dibenarkan. Jika undang-undang privasi negeri di Amerika Syarikat
terpakai, mesej Google membolehkan anda menolak penjualan atau perkongsian maklumat peribadi untuk iklan
bersasar.</p>
<p>Jika pilihan ini terpakai kepada anda, anda boleh mengubahnya bila-bila masa di <strong>Tetapan → Pilihan
privasi iklan</strong>. Anda juga boleh menetapkan semula atau memadam ID pengiklanan dalam tetapan telefon anda
(biasanya Tetapan → Google → Iklan, atau Tetapan → Privasi → Iklan), dan anda boleh membuang semua iklan dengan
membeli Premium.</p>"""),
        ("purchases", "5. Pembelian (Google Play Billing)", """
<p>MyBudgetly Premium ialah pembelian sekali bayar melalui <strong>Google Play</strong>. Google memproses bayaran
di bawah terma dan dasar privasinya sendiri; kami tidak pernah melihat butiran kad atau bank anda. Aplikasi
bertanya kepada Google Play sama ada akaun Google anda memiliki Premium dan mengingati jawapannya, secara
disulitkan, dalam telefon anda. Google mungkin berkongsi maklumat pesanan dengan kami (seperti nombor pesanan,
tarikh, harga dan negara) untuk perakaunan, bayaran balik dan sokongan, seperti yang dilakukannya untuk setiap
pembangun Play. Lihat <a href="https://policies.google.com/privacy?hl=ms" rel="noopener">Dasar Privasi
Google</a>.</p>"""),
        ("exports", "6. Sandaran dan eksport", """
<p>Sandaran dan eksport (fail sandaran, laporan CSV dan PDF) hanya dibuat apabila anda minta, dan hanya pergi ke
tempat yang anda hantar melalui dialog simpan atau helaian kongsi Android, contohnya storan telefon, Google Drive
anda sendiri atau e-mel. MyBudgetly tidak pernah memuat naiknya sendiri.</p>
<ul>
<li><strong>Fail sandaran</strong> disulitkan dengan kata laluan pilihan anda (AES-256-GCM, kunci diterbitkan
dengan PBKDF2). Tanpa kata laluan itu tiada sesiapa, termasuk kami, boleh membukanya. Anda memilih sama ada untuk
menyertakan foto resit.</li>
<li><strong>Fail CSV dan PDF tidak disulitkan.</strong> Layan ia seperti dokumen lain yang mengandungi maklumat
kewangan anda.</li>
<li>Sebaik sahaja fail keluar dari aplikasi, perkhidmatan yang anda hantar kepadanya (seperti Google Drive)
mengendalikannya di bawah dasarnya sendiri.</li>
</ul>"""),
        ("notifications", "7. Peringatan", """
<p>Peringatan bil dan hutang ialah pemberitahuan yang dijadualkan dalam telefon anda. Ia tidak pernah
menunjukkan jumlah, dan nama hutang hanya dipaparkan jika anda menghidupkannya. Tiada maklumat peringatan
dihantar ke mana-mana.</p>"""),
        ("permissions", "8. Kebenaran yang digunakan oleh aplikasi", """
<table>
<thead><tr><th>Kebenaran</th><th>Sebab</th></tr></thead>
<tbody>
<tr><td>Internet, keadaan rangkaian</td><td>Iklan (versi percuma) dan pembelian Google Play sahaja</td></tr>
<tr><td>ID pengiklanan, perkhidmatan iklan (AD_ID, Privacy Sandbox)</td><td>Iklan (versi percuma)</td></tr>
<tr><td>Pengebilan Google Play</td><td>Membeli dan memulihkan Premium</td></tr>
<tr><td>Pemberitahuan, jalan semasa permulaan, getaran</td><td>Peringatan bil dan hutang, termasuk selepas telefon
dimulakan semula</td></tr>
<tr><td>Biometrik / cap jari</td><td>Buka kunci aplikasi dengan cap jari atau wajah (pilihan)</td></tr>
<tr><td>Wake lock, perkhidmatan latar depan</td><td>Ditambah oleh perpustakaan iklan Google untuk tugas latar
belakangnya</td></tr>
</tbody></table>
<p>MyBudgetly tidak meminta kebenaran kamera, lokasi, kenalan, mikrofon, SMS atau storan.</p>"""),
        ("sharing", "9. Siapa yang menerima data", """
<p>Kami tidak menerima, menjual atau berkongsi data kewangan anda. Satu-satunya pihak ketiga yang menerima
sebarang maklumat daripada aplikasi ialah <strong>Google</strong>, seperti diterangkan di atas (AdMob dan UMP
untuk iklan dalam versi percuma, Google Play untuk pembelian, ML Kit untuk diagnostik perpustakaan). Google
mungkin memproses maklumat ini di negara di luar Malaysia di bawah perlindungannya sendiri.</p>"""),
        ("retention", "10. Penyimpanan dan pemadaman data", """
<ul>
<li><strong>Dalam aplikasi:</strong> Tetapan → Padam semua data memadam secara kekal transaksi, dompet, bajet,
bil, hutang, simpanan, foto resit, profil, tetapan dan kunci aplikasi daripada telefon ini. Anda boleh memadam
foto resit sahaja di Tetapan → Foto resit. Menyahpasang aplikasi juga membuang semua datanya.</li>
<li><strong>Fail sandaran dan eksport</strong> yang anda buat berada di bawah kawalan anda; padamkannya di tempat
anda menyimpannya.</li>
<li><strong>Memulihkan sandaran</strong> menggantikan semua data dalam aplikasi pada telefon itu dengan kandungan
sandaran.</li>
<li><strong>Data iklan</strong> disimpan oleh Google di bawah dasar penyimpanannya sendiri. Anda boleh menetapkan
semula atau memadam ID pengiklanan dalam tetapan telefon anda.</li>
<li>Oleh sebab kami tidak menyimpan data peribadi dalam sistem kami sendiri, tiada apa-apa untuk kami padamkan
bagi pihak anda. Jika anda menghantar e-mel kepada kami, kami menyimpan mesej anda hanya selama yang perlu untuk
menjawabnya dan kemudian memadamnya.</li>
</ul>"""),
        ("rights", "11. Hak anda", """
<p>Di bawah PDPA (dan GDPR atau undang-undang negeri AS jika terpakai), anda boleh meminta untuk mengakses,
membetulkan atau memadam data peribadi, membantah atau mengehadkan pemprosesannya, dan menarik balik
persetujuan. Data kewangan anda berada di bawah kawalan anda sendiri dalam telefon anda. Untuk data yang diproses
oleh Google bagi iklan, gunakan Pilihan privasi iklan dalam aplikasi, tetapan ID pengiklanan anda, atau alat
Google di <a href="https://myadcenter.google.com" rel="noopener">Pusat Iklan Saya</a>. Anda dialu-alukan untuk
menghubungi kami di <a href="mailto:{email}">{email}</a> untuk sebarang soalan; anda juga boleh membuat aduan
kepada pihak berkuasa perlindungan data anda.</p>""".replace("{email}", EMAIL)),
        ("children", "12. Kanak-kanak", """
<p>MyBudgetly ialah aplikasi kewangan peribadi untuk orang dewasa dan tidak ditujukan kepada kanak-kanak bawah 13
tahun. Kami tidak dengan sengaja mengumpul maklumat daripada kanak-kanak. Jika anda bimbang seorang kanak-kanak
telah menggunakan aplikasi ini, hubungi kami.</p>"""),
        ("security", "13. Keselamatan", """
<p>Data anda disulitkan dalam telefon dengan kunci yang disimpan dalam storan kunci selamat Android. Anda boleh
menambah PIN dengan buka kunci cap jari atau wajah, menyembunyikan baki dan menyekat tangkapan skrin. Tiada
kaedah yang selamat sepenuhnya: hidupkan kunci skrin telefon anda, simpan kata laluan sandaran dengan selamat,
dan buat sandaran dengan kerap.</p>"""),
        ("website", "14. Laman web ini", """
<p>Laman web ini dihoskan di GitHub Pages. Ia tidak menggunakan kuki, analitik atau skrip dan fon pihak ketiga.
Pilihan tema cerah atau gelap anda disimpan hanya dalam storan setempat pelayar anda. GitHub, sebagai hos,
mungkin merekod maklumat teknikal seperti alamat IP anda untuk tujuan keselamatan; lihat
<a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement" rel="noopener">Penyata
Privasi GitHub</a>.</p>"""),
        ("changes", "15. Perubahan kepada dasar ini", """
<p>Jika ada perubahan, kami akan mengemas kini halaman ini dan tarikh berkuat kuasanya, dan menyebut perubahan
penting dalam nota keluaran aplikasi.</p>"""),
        ("contact", "16. Hubungi kami", f"""
<p>Owns Creative Studio, Malaysia<br>E-mel: <a href="mailto:{EMAIL}">{EMAIL}</a><br>
Bantuan lanjut: <a href="{L}support/">Hubungi &amp; Bantuan</a></p>
<p class="muted small">Jika terdapat percanggahan antara versi Bahasa Melayu dan versi English dasar ini, versi
English akan diguna pakai.</p>"""),
    ]
    return ("Dasar Privasi · MyBudgetly",
            "Cara MyBudgetly mengendalikan maklumat anda: data kewangan kekal disulitkan dalam telefon anda; versi "
            "percuma memaparkan iklan Google AdMob; pembelian melalui Google Play.",
            prose_page(lang, "Dasar Privasi", "Undang-undang", intro, S))


def terms(lang, rel):
    L = rel_lang(lang, rel)
    if lang == "en":
        intro = (
            '<p class="lead">These terms apply when you download or use MyBudgetly. Please read them; by using '
            "the app you agree to them.</p>"
            f'<p class="muted small">Effective date: {EFFECTIVE["en"]} · Owns Creative Studio, Malaysia · '
            f'<a href="mailto:{EMAIL}">{EMAIL}</a></p>'
        )
        S = [
            ("about", "1. About MyBudgetly", f"""
<p>MyBudgetly (“the app”) is a personal budgeting tool for Android, published by Owns Creative Studio, Malaysia
(“we”, “us”). It helps you record and organise your own financial information on your own phone.</p>
<div class="callout"><p><strong>MyBudgetly is not a bank, lender, e-wallet, payment service or financial
advisory service.</strong> It does not hold or move money, does not connect to your bank or e-wallet accounts,
does not provide credit, and does not give financial, investment, tax or legal advice.</p></div>"""),
            ("disclaimer", "2. Personal finance disclaimer", """
<ul>
<li>Everything in the app (balances, budgets, reports, savings plans, ASB / Tabung Haji / EPF figures, loan and
payoff calculations, receipt suggestions) is based on what you enter and is for <strong>your personal
information only</strong>.</li>
<li>Calculations such as flat-rate interest, monthly savings needed and debt payoff plans are <strong>estimates
</strong>. They may differ from your bank’s, lender’s or fund’s actual figures, which always take precedence.</li>
<li>Receipt scanning can misread text. Check every suggestion before you save it.</li>
<li>Decisions you make about your money are your own. For important decisions, talk to a licensed financial
adviser.</li>
</ul>"""),
            ("responsibilities", "3. Your responsibilities", """
<ul>
<li>Your data is stored only on your phone, and we cannot access or recover it. <strong>You are responsible for
making backups</strong> and for keeping your backup password and app PIN safe. A forgotten backup password or PIN
cannot be recovered by anyone.</li>
<li>Keep your phone secure (screen lock, up-to-date software) and be careful who you share export files with;
CSV and PDF files are not encrypted.</li>
<li>Use the app lawfully and only for your own personal, non-commercial purposes. Do not copy, modify, reverse
engineer, resell or redistribute the app, except as the law allows.</li>
</ul>"""),
            ("premium", "4. MyBudgetly Premium (lifetime purchase)", f"""
<ul>
<li>Premium is a <strong>one-time, non-consumable in-app purchase</strong> sold only through Google Play. It is
<strong>not a subscription</strong> and is never charged again. We do not sell Premium anywhere else.</li>
<li>The price is shown by Google Play before you pay. The launch price is {LAUNCH_PRICE}; the regular price is
{REGULAR_PRICE}. Prices may change for future buyers and may differ by country, currency and tax; a price change
never affects a purchase you have already made.</li>
<li>“Lifetime” means for as long as MyBudgetly is offered and supported on Google Play. Premium is linked to the
Google account used to buy it and is personal and non-transferable. You can restore it on another Android phone
signed in to the same Google account (Settings → MyBudgetly Premium → Restore purchase), subject to Google Play’s
family and account rules.</li>
<li>Premium currently includes: no ads, unlimited receipt scans, unlimited PDF reports and the debt freedom
planner. We may improve or add features. We will not take away a Premium feature you paid for except where
required by law, by Google Play or Android, or for security reasons, in which case we will try to offer a fair
alternative.</li>
</ul>"""),
            ("refunds", "5. Payments and refunds", f"""
<ul>
<li>Payments are processed by Google Play under the
<a href="https://play.google.com/about/play-terms/" rel="noopener">Google Play Terms of Service</a>. We never see
your payment details.</li>
<li>Refunds follow <a href="https://support.google.com/googleplay/answer/2479637" rel="noopener">Google Play’s
refund policy</a>. You can request a refund through Google Play (for example from your order history). If you
have a problem with Premium, contact us at <a href="mailto:{EMAIL}">{EMAIL}</a> and we will help; we may issue a
refund through Google Play where appropriate.</li>
<li>If a purchase is refunded or reversed, Premium is removed.</li>
<li>Nothing in these terms limits your rights under the Consumer Protection Act 1999 or other laws that cannot
be excluded.</li>
</ul>"""),
            ("ads", "6. Ads and rewarded ads", """
<ul>
<li>The free version shows ads served by Google AdMob, including a banner at the end of the Home and Reports
screens. Ads are third-party content: we do not endorse the products advertised, and dealings with advertisers
are between you and them.</li>
<li>Where the law requires it, you will be asked for consent before ads are personalised; see the
<a href="{L}privacy/">Privacy Policy</a>.</li>
<li><strong>Rewarded ads</strong> are shown only when you choose “Watch an ad”. If you watch the ad to the end,
you receive the reward offered at that time (currently 3 extra receipt scans for the current month, or one PDF
export). Rewards have no cash value, cannot be transferred or exchanged, and extra scans expire at the end of the
month.</li>
<li>Ads depend on Google and on your connection; an ad may not always be available, and no reward is given if the
ad does not finish. Do not attempt to manipulate ads or rewards (for example with automated tools); we may limit
rewards if they are misused.</li>
</ul>""".replace("{L}", L)),
            ("availability", "7. Availability and changes", """
<p>We work hard to keep MyBudgetly reliable, but the app is provided “as is” and “as available”. We may update,
change or stop offering the app or features. If we ever stop offering MyBudgetly, the copy installed on your
phone keeps working with your data on your phone as long as your device supports it, and you can still export
your data.</p>"""),
            ("liability", "8. Limitation of liability", """
<p>To the extent permitted by law, we are not liable for indirect or consequential losses, for financial
decisions made using the app, for loss of data that was not backed up, or for errors in calculations or receipt
suggestions. Our total liability for any claim relating to the app is limited to the amount you paid for
Premium. Nothing in these terms excludes liability that cannot be excluded by law.</p>"""),
            ("ip", "9. Intellectual property", """
<p>The MyBudgetly name, logo, design and software belong to Owns Creative Studio. We grant you a personal,
non-exclusive, non-transferable licence to use the app on devices you own or control, in line with these terms
and Google Play’s terms. Third-party components are used under their own licences. Google Play is a trademark of
Google LLC.</p>"""),
            ("law", "10. Governing law", """
<p>These terms are governed by the laws of Malaysia. If a dispute cannot be resolved by contacting us first, it
will be handled by the courts of Malaysia, without affecting any mandatory consumer rights you have where you
live.</p>"""),
            ("changes", "11. Changes to these terms", """
<p>We may update these terms, for example when we add features. We will change the effective date above and,
for important changes, mention them in the app’s release notes. Continuing to use the app means you accept the
updated terms.</p>"""),
            ("contact", "12. Contact", f"""
<p>Owns Creative Studio, Malaysia · <a href="mailto:{EMAIL}">{EMAIL}</a> ·
<a href="{L}support/">Contact &amp; Support</a></p>"""),
        ]
        return ("Terms & Conditions · MyBudgetly",
                "The terms for using MyBudgetly: personal finance disclaimer, Lifetime Premium, ads and rewarded "
                "ads, refunds and your responsibilities.",
                prose_page(lang, "Terms &amp; Conditions", "Legal", intro, S))
    intro = (
        '<p class="lead">Terma ini terpakai apabila anda memuat turun atau menggunakan MyBudgetly. Sila baca; '
        "dengan menggunakan aplikasi ini anda bersetuju dengannya.</p>"
        f'<p class="muted small">Tarikh berkuat kuasa: {EFFECTIVE["ms"]} · Owns Creative Studio, Malaysia · '
        f'<a href="mailto:{EMAIL}">{EMAIL}</a></p>'
    )
    S = [
        ("about", "1. Tentang MyBudgetly", """
<p>MyBudgetly (“aplikasi”) ialah alat bajet peribadi untuk Android, diterbitkan oleh Owns Creative Studio,
Malaysia (“kami”). Ia membantu anda merekod dan menyusun maklumat kewangan anda sendiri dalam telefon anda
sendiri.</p>
<div class="callout"><p><strong>MyBudgetly bukan bank, pemberi pinjaman, e-dompet, perkhidmatan pembayaran atau
perkhidmatan nasihat kewangan.</strong> Ia tidak menyimpan atau memindahkan wang, tidak bersambung kepada akaun
bank atau e-dompet anda, tidak memberikan kredit, dan tidak memberikan nasihat kewangan, pelaburan, cukai atau
undang-undang.</p></div>"""),
        ("disclaimer", "2. Penafian kewangan peribadi", """
<ul>
<li>Semua dalam aplikasi (baki, bajet, laporan, pelan simpanan, angka ASB / Tabung Haji / KWSP, pengiraan
pinjaman dan pelunasan, cadangan resit) adalah berdasarkan apa yang anda masukkan dan adalah <strong>untuk
maklumat peribadi anda sahaja</strong>.</li>
<li>Pengiraan seperti faedah kadar rata, simpanan bulanan yang diperlukan dan pelan pelunasan hutang adalah
<strong>anggaran</strong>. Ia mungkin berbeza daripada angka sebenar bank, pemberi pinjaman atau dana anda, yang
sentiasa diutamakan.</li>
<li>Imbasan resit boleh tersalah baca. Semak setiap cadangan sebelum menyimpannya.</li>
<li>Keputusan kewangan anda adalah tanggungjawab anda sendiri. Untuk keputusan penting, berbincang dengan
penasihat kewangan berlesen.</li>
</ul>"""),
        ("responsibilities", "3. Tanggungjawab anda", """
<ul>
<li>Data anda disimpan hanya dalam telefon anda, dan kami tidak dapat mengakses atau memulihkannya. <strong>Anda
bertanggungjawab membuat sandaran</strong> dan menyimpan kata laluan sandaran serta PIN aplikasi dengan selamat.
Kata laluan sandaran atau PIN yang dilupakan tidak boleh dipulihkan oleh sesiapa pun.</li>
<li>Pastikan telefon anda selamat (kunci skrin, perisian terkini) dan berhati-hati dengan siapa anda berkongsi
fail eksport; fail CSV dan PDF tidak disulitkan.</li>
<li>Gunakan aplikasi secara sah dan hanya untuk tujuan peribadi, bukan komersial. Jangan salin, ubah suai,
jurutera balik, jual semula atau edar semula aplikasi, kecuali seperti yang dibenarkan oleh undang-undang.</li>
</ul>"""),
        ("premium", "4. MyBudgetly Premium (pembelian seumur hidup)", f"""
<ul>
<li>Premium ialah <strong>pembelian dalam aplikasi sekali bayar dan tidak boleh guna habis</strong> yang dijual
hanya melalui Google Play. Ia <strong>bukan langganan</strong> dan tidak akan dicaj lagi. Kami tidak menjual
Premium di tempat lain.</li>
<li>Harga ditunjukkan oleh Google Play sebelum anda membayar. Harga pelancaran ialah {LAUNCH_PRICE}; harga biasa
ialah {REGULAR_PRICE}. Harga mungkin berubah untuk pembeli akan datang dan mungkin berbeza mengikut negara, mata
wang dan cukai; perubahan harga tidak menjejaskan pembelian yang telah anda buat.</li>
<li>“Seumur hidup” bermaksud selagi MyBudgetly ditawarkan dan disokong di Google Play. Premium dipautkan kepada
akaun Google yang digunakan untuk membelinya dan adalah peribadi serta tidak boleh dipindah milik. Anda boleh
memulihkannya pada telefon Android lain yang log masuk dengan akaun Google yang sama (Tetapan → MyBudgetly
Premium → Pulihkan pembelian), tertakluk kepada peraturan keluarga dan akaun Google Play.</li>
<li>Premium kini termasuk: tiada iklan, imbasan resit tanpa had, laporan PDF tanpa had dan perancang bebas
hutang. Kami mungkin menambah baik atau menambah ciri. Kami tidak akan menarik balik ciri Premium yang telah anda
bayar kecuali jika dikehendaki oleh undang-undang, oleh Google Play atau Android, atau atas sebab keselamatan,
dan dalam keadaan itu kami akan cuba menawarkan alternatif yang adil.</li>
</ul>"""),
        ("refunds", "5. Bayaran dan bayaran balik", f"""
<ul>
<li>Bayaran diproses oleh Google Play di bawah
<a href="https://play.google.com/about/play-terms/" rel="noopener">Terma Perkhidmatan Google Play</a>. Kami tidak
pernah melihat butiran pembayaran anda.</li>
<li>Bayaran balik mengikut <a href="https://support.google.com/googleplay/answer/2479637?hl=ms"
rel="noopener">dasar bayaran balik Google Play</a>. Anda boleh meminta bayaran balik melalui Google Play
(contohnya daripada sejarah pesanan anda). Jika anda menghadapi masalah dengan Premium, hubungi kami di
<a href="mailto:{EMAIL}">{EMAIL}</a> dan kami akan membantu; kami mungkin memberikan bayaran balik melalui Google
Play jika wajar.</li>
<li>Jika pembelian dibayar balik atau dibatalkan, Premium akan dibuang.</li>
<li>Tiada apa-apa dalam terma ini mengehadkan hak anda di bawah Akta Perlindungan Pengguna 1999 atau
undang-undang lain yang tidak boleh dikecualikan.</li>
</ul>"""),
        ("ads", "6. Iklan dan iklan berganjaran", """
<ul>
<li>Versi percuma memaparkan iklan yang disediakan oleh Google AdMob, termasuk sepanduk di hujung skrin Utama dan
Laporan. Iklan ialah kandungan pihak ketiga: kami tidak menyokong produk yang diiklankan, dan urusan dengan
pengiklan adalah antara anda dan mereka.</li>
<li>Jika undang-undang memerlukannya, anda akan diminta persetujuan sebelum iklan diperibadikan; lihat
<a href="{L}privacy/">Dasar Privasi</a>.</li>
<li><strong>Iklan berganjaran</strong> hanya dipaparkan apabila anda memilih “Tonton iklan”. Jika anda menonton
iklan hingga tamat, anda menerima ganjaran yang ditawarkan pada masa itu (kini 3 imbasan resit tambahan untuk
bulan semasa, atau satu eksport PDF). Ganjaran tiada nilai tunai, tidak boleh dipindah atau ditukar, dan imbasan
tambahan luput pada akhir bulan.</li>
<li>Iklan bergantung kepada Google dan sambungan anda; iklan mungkin tidak sentiasa tersedia, dan tiada ganjaran
diberikan jika iklan tidak tamat. Jangan cuba memanipulasi iklan atau ganjaran (contohnya dengan alat automatik);
kami mungkin mengehadkan ganjaran jika disalahgunakan.</li>
</ul>""".replace("{L}", L)),
        ("availability", "7. Ketersediaan dan perubahan", """
<p>Kami berusaha memastikan MyBudgetly boleh dipercayai, tetapi aplikasi disediakan “seadanya” dan “seperti yang
tersedia”. Kami mungkin mengemas kini, mengubah atau berhenti menawarkan aplikasi atau ciri. Jika kami berhenti
menawarkan MyBudgetly, salinan yang dipasang dalam telefon anda terus berfungsi dengan data dalam telefon anda
selagi peranti anda menyokongnya, dan anda masih boleh mengeksport data anda.</p>"""),
        ("liability", "8. Had liabiliti", """
<p>Setakat yang dibenarkan oleh undang-undang, kami tidak bertanggungjawab atas kerugian tidak langsung atau
berbangkit, atas keputusan kewangan yang dibuat menggunakan aplikasi, atas kehilangan data yang tidak disandarkan,
atau atas kesilapan dalam pengiraan atau cadangan resit. Jumlah liabiliti kami bagi sebarang tuntutan berkaitan
aplikasi adalah terhad kepada jumlah yang anda bayar untuk Premium. Tiada apa-apa dalam terma ini mengecualikan
liabiliti yang tidak boleh dikecualikan oleh undang-undang.</p>"""),
        ("ip", "9. Harta intelek", """
<p>Nama, logo, reka bentuk dan perisian MyBudgetly adalah milik Owns Creative Studio. Kami memberikan anda lesen
peribadi, tidak eksklusif dan tidak boleh dipindah milik untuk menggunakan aplikasi pada peranti yang anda miliki
atau kawal, selaras dengan terma ini dan terma Google Play. Komponen pihak ketiga digunakan di bawah lesen
masing-masing. Google Play ialah tanda dagangan Google LLC.</p>"""),
        ("law", "10. Undang-undang yang mentadbir", """
<p>Terma ini ditadbir oleh undang-undang Malaysia. Jika pertikaian tidak dapat diselesaikan dengan menghubungi
kami dahulu, ia akan dikendalikan oleh mahkamah Malaysia, tanpa menjejaskan hak pengguna mandatori anda di tempat
anda tinggal.</p>"""),
        ("changes", "11. Perubahan kepada terma ini", """
<p>Kami mungkin mengemas kini terma ini, contohnya apabila kami menambah ciri. Kami akan menukar tarikh berkuat
kuasa di atas dan, bagi perubahan penting, menyebutnya dalam nota keluaran aplikasi. Terus menggunakan aplikasi
bermaksud anda menerima terma yang dikemas kini.</p>"""),
        ("contact", "12. Hubungi kami", f"""
<p>Owns Creative Studio, Malaysia · <a href="mailto:{EMAIL}">{EMAIL}</a> ·
<a href="{L}support/">Hubungi &amp; Bantuan</a></p>
<p class="muted small">Jika terdapat percanggahan antara versi Bahasa Melayu dan versi English terma ini, versi
English akan diguna pakai.</p>"""),
    ]
    return ("Terma & Syarat · MyBudgetly",
            "Terma penggunaan MyBudgetly: penafian kewangan peribadi, Premium seumur hidup, iklan dan iklan "
            "berganjaran, bayaran balik dan tanggungjawab anda.",
            prose_page(lang, "Terma &amp; Syarat", "Undang-undang", intro, S))


def support(lang, rel):
    L = rel_lang(lang, rel)
    en = lang == "en"
    if en:
        t = dict(
            title="Contact & Support · MyBudgetly",
            desc="Get help with MyBudgetly: FAQ, how to back up and restore your data, how to restore Premium on a "
            "new phone, and how to contact Owns Creative Studio.",
            eyebrow="Support", h1="How can we help?",
            lead="Answers to common questions, step-by-step guides, and a direct line to the people who make "
            "MyBudgetly.",
            contact_h="Contact us", contact_p="Email us in English or Bahasa Melayu. We usually reply within "
            "two working days.",
            dev="Developer", country="Malaysia",
            never="Never send us your backup password, PIN, bank details or screenshots showing your balances. "
            "We will never ask for them.",
            include="To help us help you, include your phone model, Android version and the MyBudgetly version "
            "(Settings → About).",
            backup_h="Back up your data",
            backup=[
                "Open <strong>Settings → Backup &amp; restore</strong> and tap <strong>Back up now</strong>.",
                "Choose a password of at least 8 characters and enter it twice. Write it down somewhere safe: "
                "<strong>if you forget it, the backup cannot be opened</strong>, not even by us.",
                "Choose whether to <strong>include receipt photos</strong>.",
                "Tap <strong>Save backup</strong> to save the file on your phone, or <strong>Share backup</strong> "
                "to send it to your own Google Drive, email or another app.",
                "Keep a recent backup somewhere other than your phone, so you can restore it if your phone is lost "
                "or replaced.",
            ],
            restore_h="Restore on a new phone",
            restore=[
                "Install MyBudgetly on the new phone and open it.",
                "Go to <strong>Settings → Backup &amp; restore</strong> and tap <strong>Restore from a "
                "backup</strong>.",
                "Pick your backup file (for example from Google Drive or Downloads).",
                "Enter the backup password and check the summary (date and number of transactions).",
                "Tap <strong>Replace and restore</strong>. Everything in MyBudgetly on that phone is replaced by the "
                "backup. Your app lock settings stay as they are.",
            ],
            premium_h="Restore Premium",
            premium=[
                "Make sure the phone’s Google Play is signed in to the <strong>same Google account</strong> you used "
                "to buy Premium.",
                "Open <strong>Settings → MyBudgetly Premium</strong>.",
                "Tap <strong>Restore purchase</strong>. Premium is restored without paying again.",
                "Still not working? Check your internet connection, update Google Play, then try again. If it still "
                "fails, email us with your Google Play order number (starting with GPA.); you can find it in the "
                "Google Play purchase email or in Google Play → Payments &amp; subscriptions → Budget &amp; "
                "history.",
            ],
            faq_h="Frequently asked questions",
            faq=[
                ("Is MyBudgetly free?",
                 "Yes. Budgets, wallets, bills, debts, savings goals, reports, CSV export, app lock, encryption and "
                 "backup are all free. The free version shows small ads and includes 5 receipt scans a month. "
                 f"<a href=\"{L}premium/\">Premium</a> is an optional one-time purchase."),
                ("Do I need an internet connection?",
                 "No. MyBudgetly works fully offline. An internet connection is only used to show ads in the free "
                 "version and to buy or restore Premium through Google Play."),
                ("Does MyBudgetly connect to my bank or e-wallet?",
                 "No. MyBudgetly never asks for bank logins and does not read your accounts or SMS. You enter "
                 "transactions yourself (or scan a receipt), which keeps your banking credentials completely "
                 "private."),
                ("Where is my data stored? Can you see it?",
                 "Only on your phone, in an encrypted database. There is no MyBudgetly account or server, so we "
                 f"cannot see your data. Read the <a href=\"{L}privacy/\">Privacy Policy</a> for details."),
                ("What happens if I lose my phone or uninstall the app?",
                 "Your data is removed with the app and we cannot recover it. Make regular backups and keep a copy "
                 "off your phone (for example in your Google Drive), then restore it on your new phone."),
                ("I forgot my PIN. What can I do?",
                 "For your security, the PIN cannot be recovered or reset by anyone. On the lock screen tap "
                 "<strong>Forgot PIN?</strong> to erase all MyBudgetly data on the phone, then restore your latest "
                 "backup."),
                ("I forgot my backup password.",
                 "Backups are encrypted with your password, and nobody can open a backup without it, including us. "
                 "Make a new backup with a password you will remember."),
                ("Does the receipt scanner upload my photos?",
                 "No. Text recognition (Google ML Kit) runs on your phone. Photos are encrypted inside the app and "
                 "are never uploaded."),
                ("Which currencies are supported?",
                 "24 currencies, including MYR, SGD, BND, IDR, THB, PHP, USD, EUR, GBP, AUD and JPY. Changing the "
                 "currency changes how amounts are shown; it does not convert stored amounts."),
                ("Can I change my ad privacy choices?",
                 "Yes. Where Google’s consent rules apply to you, go to <strong>Settings → Ad privacy "
                 "choices</strong>. Buying Premium removes all ads."),
                ("How do I delete all my data?",
                 "Go to <strong>Settings → Delete all data</strong>, or uninstall the app. Backup and export files "
                 "you saved elsewhere must be deleted where you saved them."),
                ("Is there an iPhone version?",
                 "Not yet. An iPhone version is planned after the Android launch."),
                ("How do I get a refund?",
                 "Purchases are made through Google Play, so refunds follow Google Play’s refund policy. You can "
                 "request one from your Google Play order history, or email us and we will help. See the "
                 f"<a href=\"{L}terms/#refunds\">Terms</a>."),
            ],
        )
    else:
        t = dict(
            title="Hubungi & Bantuan · MyBudgetly",
            desc="Dapatkan bantuan untuk MyBudgetly: soalan lazim, cara membuat sandaran dan memulihkan data, cara "
            "memulihkan Premium pada telefon baharu, dan cara menghubungi Owns Creative Studio.",
            eyebrow="Bantuan", h1="Bagaimana kami boleh membantu?",
            lead="Jawapan kepada soalan lazim, panduan langkah demi langkah, dan hubungan terus dengan pembangun "
            "MyBudgetly.",
            contact_h="Hubungi kami", contact_p="E-mel kami dalam Bahasa Melayu atau English. Kami biasanya "
            "membalas dalam dua hari bekerja.",
            dev="Pembangun", country="Malaysia",
            never="Jangan sekali-kali hantar kata laluan sandaran, PIN, butiran bank atau tangkapan skrin yang "
            "menunjukkan baki anda. Kami tidak akan memintanya.",
            include="Untuk membantu kami, sertakan model telefon, versi Android dan versi MyBudgetly anda "
            "(Tetapan → Perihal).",
            backup_h="Buat sandaran data anda",
            backup=[
                "Buka <strong>Tetapan → Sandaran &amp; pemulihan</strong> dan ketik <strong>Sandarkan "
                "sekarang</strong>.",
                "Pilih kata laluan sekurang-kurangnya 8 aksara dan masukkan dua kali. Catat di tempat selamat: "
                "<strong>jika anda terlupa, sandaran tidak boleh dibuka</strong>, walaupun oleh kami.",
                "Pilih sama ada untuk <strong>menyertakan foto resit</strong>.",
                "Ketik <strong>Simpan sandaran</strong> untuk menyimpan fail dalam telefon, atau <strong>Kongsi "
                "sandaran</strong> untuk menghantarnya ke Google Drive, e-mel atau aplikasi lain milik anda.",
                "Simpan sandaran terkini di tempat selain telefon anda, supaya anda boleh memulihkannya jika "
                "telefon hilang atau ditukar.",
            ],
            restore_h="Pulihkan pada telefon baharu",
            restore=[
                "Pasang MyBudgetly pada telefon baharu dan bukanya.",
                "Pergi ke <strong>Tetapan → Sandaran &amp; pemulihan</strong> dan ketik <strong>Pulihkan daripada "
                "sandaran</strong>.",
                "Pilih fail sandaran anda (contohnya daripada Google Drive atau Muat Turun).",
                "Masukkan kata laluan sandaran dan semak ringkasannya (tarikh dan bilangan transaksi).",
                "Ketik <strong>Ganti dan pulihkan</strong>. Semua data MyBudgetly pada telefon itu digantikan "
                "dengan sandaran. Tetapan kunci aplikasi anda kekal.",
            ],
            premium_h="Pulihkan Premium",
            premium=[
                "Pastikan Google Play pada telefon log masuk dengan <strong>akaun Google yang sama</strong> yang "
                "digunakan untuk membeli Premium.",
                "Buka <strong>Tetapan → MyBudgetly Premium</strong>.",
                "Ketik <strong>Pulihkan pembelian</strong>. Premium dipulihkan tanpa perlu membayar lagi.",
                "Masih tidak berjaya? Semak sambungan internet, kemas kini Google Play, dan cuba lagi. Jika masih "
                "gagal, e-mel kami dengan nombor pesanan Google Play anda (bermula dengan GPA.); anda boleh "
                "menemuinya dalam e-mel pembelian Google Play atau di Google Play → Pembayaran &amp; langganan → "
                "Bajet &amp; sejarah.",
            ],
            faq_h="Soalan lazim",
            faq=[
                ("Adakah MyBudgetly percuma?",
                 "Ya. Bajet, dompet, bil, hutang, matlamat simpanan, laporan, eksport CSV, kunci aplikasi, "
                 "penyulitan dan sandaran semuanya percuma. Versi percuma memaparkan iklan kecil dan termasuk 5 "
                 f"imbasan resit sebulan. <a href=\"{L}premium/\">Premium</a> ialah pembelian sekali bayar pilihan."),
                ("Adakah saya memerlukan sambungan internet?",
                 "Tidak. MyBudgetly berfungsi sepenuhnya tanpa internet. Sambungan internet hanya digunakan untuk "
                 "memaparkan iklan dalam versi percuma dan untuk membeli atau memulihkan Premium melalui Google "
                 "Play."),
                ("Adakah MyBudgetly bersambung kepada bank atau e-dompet saya?",
                 "Tidak. MyBudgetly tidak pernah meminta log masuk bank dan tidak membaca akaun atau SMS anda. Anda "
                 "memasukkan transaksi sendiri (atau mengimbas resit), jadi butiran perbankan anda kekal "
                 "sepenuhnya peribadi."),
                ("Di mana data saya disimpan? Bolehkah anda melihatnya?",
                 "Hanya dalam telefon anda, dalam pangkalan data yang disulitkan. Tiada akaun atau pelayan "
                 f"MyBudgetly, jadi kami tidak dapat melihat data anda. Baca <a href=\"{L}privacy/\">Dasar "
                 "Privasi</a> untuk butiran."),
                ("Apa berlaku jika telefon saya hilang atau aplikasi dinyahpasang?",
                 "Data anda dibuang bersama aplikasi dan kami tidak dapat memulihkannya. Buat sandaran dengan kerap "
                 "dan simpan salinan di luar telefon (contohnya dalam Google Drive anda), kemudian pulihkan pada "
                 "telefon baharu."),
                ("Saya terlupa PIN. Apa yang boleh saya buat?",
                 "Demi keselamatan anda, PIN tidak boleh dipulihkan atau ditetapkan semula oleh sesiapa. Pada skrin "
                 "kunci, ketik <strong>Lupa PIN?</strong> untuk memadam semua data MyBudgetly pada telefon, "
                 "kemudian pulihkan sandaran terkini anda."),
                ("Saya terlupa kata laluan sandaran.",
                 "Sandaran disulitkan dengan kata laluan anda, dan tiada sesiapa boleh membukanya tanpa kata laluan "
                 "itu, termasuk kami. Buat sandaran baharu dengan kata laluan yang anda ingat."),
                ("Adakah pengimbas resit memuat naik foto saya?",
                 "Tidak. Pengecaman teks (Google ML Kit) berjalan dalam telefon anda. Foto disulitkan dalam aplikasi "
                 "dan tidak pernah dimuat naik."),
                ("Mata wang apa yang disokong?",
                 "24 mata wang, termasuk MYR, SGD, BND, IDR, THB, PHP, USD, EUR, GBP, AUD dan JPY. Menukar mata wang "
                 "mengubah cara jumlah dipaparkan; ia tidak menukar jumlah yang disimpan."),
                ("Bolehkah saya mengubah pilihan privasi iklan?",
                 "Ya. Jika peraturan persetujuan Google terpakai kepada anda, pergi ke <strong>Tetapan → Pilihan "
                 "privasi iklan</strong>. Membeli Premium membuang semua iklan."),
                ("Bagaimana saya memadam semua data saya?",
                 "Pergi ke <strong>Tetapan → Padam semua data</strong>, atau nyahpasang aplikasi. Fail sandaran dan "
                 "eksport yang anda simpan di tempat lain perlu dipadam di tempat ia disimpan."),
                ("Adakah versi iPhone?",
                 "Belum. Versi iPhone dirancang selepas pelancaran Android."),
                ("Bagaimana saya mendapatkan bayaran balik?",
                 "Pembelian dibuat melalui Google Play, jadi bayaran balik mengikut dasar bayaran balik Google Play. "
                 "Anda boleh memintanya daripada sejarah pesanan Google Play, atau e-mel kami dan kami akan "
                 f"membantu. Lihat <a href=\"{L}terms/#refunds\">Terma</a>."),
            ],
        )
    steps = lambda items: "".join(f"<li>{i}</li>" for i in items)  # noqa: E731
    faq = "".join(f"<details><summary>{q}</summary><div><p>{a}</p></div></details>" for q, a in t["faq"])
    body = f"""
<section class="page-hero">
  <div class="container section-head center">
    <p class="eyebrow">{t["eyebrow"]}</p>
    <h1>{t["h1"]}</h1>
    <p class="lead">{t["lead"]}</p>
  </div>
  <div class="container">
    <div class="card reveal" id="contact">
      <div class="contact-card">
        <div class="card-icon" style="margin:0">{icon("mail")}</div>
        <div style="flex:1;min-width:240px">
          <h2 style="font-size:1.4rem;margin-bottom:4px">{t["contact_h"]}</h2>
          <p style="margin:0">{t["contact_p"]}</p>
        </div>
        <a class="btn btn-primary mail" href="mailto:{EMAIL}?subject=MyBudgetly">{EMAIL}</a>
      </div>
      <p class="small" style="margin-top:18px"><strong>{t["dev"]}:</strong> Owns Creative Studio, {t["country"]}</p>
      <p class="small">{t["include"]}</p>
      <p class="small"><strong>{t["never"]}</strong></p>
    </div>
  </div>
</section>
<section class="section-alt">
  <div class="container grid grid-3">
    <div class="card reveal" id="backup"><div class="card-icon">{icon("backup")}</div><h2 style="font-size:1.3rem">{t["backup_h"]}</h2>
      <ol class="steps" style="margin-top:20px">{steps(t["backup"])}</ol></div>
    <div class="card reveal" id="restore"><div class="card-icon">{icon("phone")}</div><h2 style="font-size:1.3rem">{t["restore_h"]}</h2>
      <ol class="steps" style="margin-top:20px">{steps(t["restore"])}</ol></div>
    <div class="card reveal" id="restore-premium"><div class="card-icon gold">{icon("star")}</div><h2 style="font-size:1.3rem">{t["premium_h"]}</h2>
      <ol class="steps" style="margin-top:20px">{steps(t["premium"])}</ol></div>
  </div>
</section>
<section id="faq">
  <div class="container">
    <div class="section-head center reveal"><h2>{t["faq_h"]}</h2></div>
    <div class="faq">{faq}</div>
  </div>
</section>
"""
    return t["title"], t["desc"], body


def not_found(lang, rel):
    t = T[lang]
    body = f"""
<section class="not-found"><div class="container">
  <p class="eyebrow">404</p><h1>{t["notfound_title"]}</h1><p class="lead" style="margin-inline:auto">{t["notfound_body"]}</p>
  <div class="actions" style="justify-content:center;margin-top:24px">
    <a class="btn btn-primary" href="/">{t["notfound_home"]}</a>
    <a class="btn btn-ghost" href="/ms/">Laman utama (BM)</a></div>
</div></section>"""
    return f"404 · MyBudgetly", t["notfound_body"], body


BUILDERS = {"": home, "features/": features, "premium/": premium, "privacy/": privacy, "terms/": terms,
            "support/": support}


# ---------------------------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------------------------


def rel_lang(lang, rel):
    """Relative path from the current page to the home of [lang]."""
    return rel + ("ms/" if lang == "ms" else "")


def page_path(lang, page):
    return ("ms/" if lang == "ms" else "") + page


def layout(lang, page, title, desc, body, base, rel, absolute=False):
    t = T[lang]
    other = "ms" if lang == "en" else "en"
    # In 404.html links must be absolute: GitHub Pages serves it at any missing path.
    R = "/" if absolute else rel
    L = R + ("ms/" if lang == "ms" else "")
    url = f"{base}/{page_path(lang, page)}"
    alt_en = f"{base}/{page_path('en', page)}"
    alt_ms = f"{base}/{page_path('ms', page)}"
    nav = "".join(
        f'<li><a href="{L}{p}"{" aria-current=\"page\"" if p == page else ""}>{escape(label)}</a></li>'
        for p, label in t["nav"]
    )
    switch_href = R + page_path(other, page)
    og_locale = "en_MY" if lang == "en" else "ms_MY"
    og_alt = "ms_MY" if lang == "en" else "en_MY"
    footer_links = (
        f'<div><h4>{t["footer_app"]}</h4><ul>'
        + "".join(f'<li><a href="{L}{p}">{escape(lab)}</a></li>' for p, lab in t["nav"][:3])
        + f'</ul></div><div><h4>{t["footer_legal"]}</h4><ul><li><a href="{L}privacy/">{t["privacy"]}</a></li>'
        f'<li><a href="{L}terms/">{escape(t["terms"])}</a></li></ul></div>'
        f'<div><h4>{t["footer_help"]}</h4><ul><li><a href="{L}support/">{escape(t["support"])}</a></li>'
        f'<li><a href="{L}support/#faq">{t["faq"]}</a></li><li><a href="mailto:{EMAIL}">{EMAIL}</a></li></ul></div>'
    )
    jsonld = ""
    if page == "" and not absolute:
        jsonld = (
            '<script type="application/ld+json">{"@context":"https://schema.org","@type":"SoftwareApplication",'
            '"name":"MyBudgetly","operatingSystem":"Android","applicationCategory":"FinanceApplication",'
            f'"description":{json_str(desc)},"url":{json_str(url)},'
            f'"image":{json_str(base + "/assets/img/logo-512.png")},'
            '"offers":{"@type":"Offer","price":"0","priceCurrency":"MYR"},'
            '"publisher":{"@type":"Organization","name":"Owns Creative Studio",'
            f'"email":{json_str(EMAIL)},"address":{{"@type":"PostalAddress","addressCountry":"MY"}}}}}}</script>'
        )
    robots = '<meta name="robots" content="noindex">' if absolute else ""
    canon = "" if absolute else (
        f'<link rel="canonical" href="{url}">'
        f'<link rel="alternate" hreflang="en" href="{alt_en}">'
        f'<link rel="alternate" hreflang="ms" href="{alt_ms}">'
        f'<link rel="alternate" hreflang="x-default" href="{alt_en}">'
    )
    return f"""<!DOCTYPE html>
<html lang="{lang}" data-theme="light">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; script-src 'self' 'sha256-{{JSONLD_HASH}}'; font-src 'self'; connect-src 'none'; frame-src 'none'; object-src 'none'; base-uri 'self'; form-action 'none'">
<meta name="referrer" content="strict-origin-when-cross-origin">
<title>{escape(title)}</title>
<meta name="description" content="{escape(desc)}">
{robots}{canon}
<meta name="theme-color" content="#0a1628">
<meta name="color-scheme" content="light dark">
<meta property="og:type" content="website">
<meta property="og:site_name" content="MyBudgetly">
<meta property="og:title" content="{escape(title)}">
<meta property="og:description" content="{escape(desc)}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{base}/assets/img/og-image.jpg">
<meta property="og:image:width" content="1024">
<meta property="og:image:height" content="500">
<meta property="og:image:alt" content="MyBudgetly: budget, track and save. Works offline, stays private.">
<meta property="og:locale" content="{og_locale}">
<meta property="og:locale:alternate" content="{og_alt}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{escape(title)}">
<meta name="twitter:description" content="{escape(desc)}">
<meta name="twitter:image" content="{base}/assets/img/og-image.jpg">
<link rel="icon" href="{R}favicon.ico" sizes="any">
<link rel="icon" type="image/png" sizes="32x32" href="{R}assets/img/favicon-32.png">
<link rel="apple-touch-icon" href="{R}assets/img/apple-touch-icon.png">
<link rel="manifest" href="{R}site.webmanifest">
<link rel="preload" href="{R}assets/fonts/PlusJakartaSans-ExtraBold.ttf" as="font" type="font/ttf" crossorigin>
<link rel="stylesheet" href="{R}assets/css/site.css">
<script src="{R}assets/js/theme.js"></script>
<script src="{R}assets/js/site.js" defer></script>
{jsonld}
</head>
<body>
<a class="skip" href="#main">{t["skip"]}</a>
<header class="site-header">
  <nav class="container nav" aria-label="Main">
    <a class="brand" href="{L}"><img src="{R}assets/img/logo-192.png" width="38" height="38" alt="">MyBudgetly</a>
    <ul class="nav-links" id="nav-links">{nav}</ul>
    <div class="nav-tools">
      <a class="icon-btn" href="{switch_href}" hreflang="{other}" lang="{other}" title="{t["switch_lang"]}" aria-label="{t["switch_lang"]}">{t["switch_short"]}</a>
      <button class="icon-btn theme-toggle" type="button" aria-label="{t["theme"]}" title="{t["theme"]}">{icon("moon", "moon")}{icon("sun", "sun")}</button>
      <button class="icon-btn menu-btn" type="button" aria-label="{t["menu"]}" aria-controls="nav-links" aria-expanded="false">{icon("menu")}</button>
    </div>
  </nav>
</header>
<main id="main">
{body}
</main>
<footer class="site-footer">
  <div class="container">
    <div class="footer-grid">
      <div><div class="footer-brand"><img src="{R}assets/img/logo-192.png" width="36" height="36" alt="">MyBudgetly</div>
        <p>{t["footer_about"]}</p><p class="small">Owns Creative Studio · Malaysia</p></div>
      {footer_links}
    </div>
    <div class="footer-bottom"><span>{t["copyright"]}</span><span>{t["trademark"]}</span></div>
  </div>
</footer>
</body>
</html>
"""


def json_str(s):
    import json

    return json.dumps(s, ensure_ascii=False)


def finalise(html):
    """Fills in the CSP hash of the inline JSON-LD block (if any)."""
    import base64
    import hashlib

    m = re.search(r'<script type="application/ld\+json">(.*?)</script>', html, re.S)
    if m:
        digest = base64.b64encode(hashlib.sha256(m.group(1).encode()).digest()).decode()
        return html.replace("{JSONLD_HASH}", digest)
    return html.replace(" 'sha256-{JSONLD_HASH}'", "")


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--base-url", default=DEFAULT_BASE, help=f"public site URL (default {DEFAULT_BASE})")
    args = ap.parse_args()
    base = args.base_url.rstrip("/")

    urls = []
    for lang in ("en", "ms"):
        for page in PAGES:
            depth = page.count("/") + (1 if lang == "ms" else 0)
            rel = "../" * depth
            title, desc, body = BUILDERS[page](lang, rel)
            html = finalise(layout(lang, page, title, desc, body, base, rel))
            write(OUT / page_path(lang, page) / "index.html", html)
            urls.append(page_path(lang, page))

    title, desc, body = not_found("en", "/")
    write(OUT / "404.html", finalise(layout("en", "", title, desc, body, base, "", absolute=True)))

    write(OUT / ".nojekyll", "")
    write(OUT / "robots.txt", f"User-agent: *\nAllow: /\n\nSitemap: {base}/sitemap.xml\n")
    entries = []
    for u in urls:
        page = u[3:] if u.startswith("ms/") else u
        entries.append(
            f"  <url><loc>{base}/{u}</loc>"
            f'<xhtml:link rel="alternate" hreflang="en" href="{base}/{page}"/>'
            f'<xhtml:link rel="alternate" hreflang="ms" href="{base}/ms/{page}"/></url>'
        )
    write(
        OUT / "sitemap.xml",
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
        + "\n".join(entries) + "\n</urlset>\n",
    )
    write(
        OUT / "site.webmanifest",
        '{"name":"MyBudgetly","short_name":"MyBudgetly","icons":[{"src":"/assets/img/logo-192.png","sizes":"192x192",'
        '"type":"image/png"},{"src":"/assets/img/logo-512.png","sizes":"512x512","type":"image/png"}],'
        '"theme_color":"#0a1628","background_color":"#0a1628","display":"browser"}\n',
    )

    ads = (OUT / "app-ads.txt").read_text()
    print(f"Built {len(urls)} pages + 404 into {OUT.relative_to(ROOT)}/ for {base}")
    if "pub-0000000000000000" in ads:
        print("WARNING: website/app-ads.txt still has the placeholder publisher ID (pub-0000000000000000).")


if __name__ == "__main__":
    main()
