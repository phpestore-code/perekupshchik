name: Build Android APK

on:
  workflow_dispatch:
  push:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.9'
      - name: Check client and capture portrait screens
        run: |
          set -eu
          tmp=$(mktemp -d)
          cp -r app/src/main/assets "$tmp/world"
          node --check "$tmp/world/online.js"
          cp tests/preview.js "$tmp/world"
          for view in intro login desk profile market mine top chat auction business battle missions rewards bank bag gov thread tradeform work contract office guest reviewcase loan site agency exchange shift rentdeal hires applicants employees adverts branch cards52 loans52 history52 rating52 savings52 transfer52; do
            sed 's|<script src="online.js">|<script src="preview.js"></script><script src="online.js">|' "$tmp/world/index.html" > "$tmp/world/$view.html"
            google-chrome --headless --disable-gpu --window-size=412,884 --hide-scrollbars --virtual-time-budget=700 --screenshot="$PWD/$view.png" "file://$tmp/world/$view.html" 2>"$tmp/errors" || { tail "$tmp/errors"; exit 1; }
          done

      - uses: actions/upload-artifact@v4
        with:
          name: Online-views
          path: '*.png'
      - name: Test migrations on isolated PostgreSQL
        run: |
          set -eu
          tmp=$(mktemp -d)
          pg=$(pg_config --bindir)
          "$pg/initdb" -D "$tmp/db" -U postgres -A trust >/dev/null
          "$pg/pg_ctl" -D "$tmp/db" -o "-h '' -k $tmp" -w start
          export PGHOST="$tmp" PGUSER=postgres
          psql -v ON_ERROR_STOP=1 <<'SQL'
          create role anon;
          create role authenticated;
          create schema auth;
          create function auth.uid() returns uuid language sql as $$select current_setting('request.jwt.claim.sub',true)::uuid$$;
          SQL
          for file in supabase/migrations/*.sql; do
            sed 's/ references auth.users(id) on delete cascade//' "$file" | psql -v ON_ERROR_STOP=1
          done
          psql -v ON_ERROR_STOP=1 -f tests/phone.sql > "$tmp/results"
          grep 'phone OK' "$tmp/results"
          "$pg/pg_ctl" -D "$tmp/db" -w stop
      - name: Verify distinct views
        run: |
          sha256sum *.png | sort
          test "$(sha256sum intro.png login.png desk.png profile.png market.png mine.png top.png chat.png auction.png business.png battle.png missions.png rewards.png bank.png bag.png gov.png thread.png tradeform.png work.png contract.png office.png guest.png reviewcase.png loan.png site.png agency.png exchange.png shift.png rentdeal.png hires.png applicants.png employees.png adverts.png branch.png cards52.png loans52.png history52.png rating52.png savings52.png transfer52.png | cut -d' ' -f1 | sort -u | wc -l)" = 40
      - name: Verify email registration settings and guest access
        continue-on-error: true
        run: |
          node <<'JS'
          const code = require('fs').readFileSync('app/src/main/assets/online.js','utf8');
          const [,url,apikey]=code.match(/const url='([^']+)',key='([^']+)'/);
          (async()=>{
            const settings=await fetch(url+'/auth/v1/settings',{headers:{apikey}});
            const data=await settings.json();
            const r=await fetch(url+'/rest/v1/rpc/estate_phone',{method:'POST',headers:{apikey,'content-type':'application/json'},body:JSON.stringify({op:'state',args:{}})});
            console.log('Email:',data.external?.email,'autoconfirm:',data.mailer_autoconfirm,'signup disabled:',data.disable_signup,'guest response:',r.status);
            if(!settings.ok||!data.external?.email||data.disable_signup||![401,403].includes(r.status))process.exit(1)
          })()
          JS
      - name: Build preview or signed APK
        env:
          STORE_B64: ${{ secrets.CITY_KEYSTORE_BASE64 }}
          CITY_PASSWORD: ${{ secrets.CITY_PASSWORD }}
        run: |
          set -eu
          if [ -z "$STORE_B64" ] && [ -z "$CITY_PASSWORD" ]; then
            gradle assembleDebug
            cp app/build/outputs/apk/debug/app-debug.apk game.apk
          else
            test -n "$STORE_B64" && test -n "$CITY_PASSWORD" || exit 1
            umask 077
            export CITY_KEYSTORE="$RUNNER_TEMP/city.p12"
            trap 'rm -f "$CITY_KEYSTORE"' EXIT
            printf '%s' "$STORE_B64" | base64 -d > "$CITY_KEYSTORE"
            unset STORE_B64
            gradle --no-daemon assembleRelease
            cp app/build/outputs/apk/release/app-release.apk game.apk
          fi
      - uses: actions/upload-artifact@v4
        with:
          name: Perekupshchik-APK
          path: game.apk








