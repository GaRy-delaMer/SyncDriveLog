#!/bin/sh
################################################################################
# SyncDriveLog - QNX Daemon & SQLite 3.24.0 Engine
# Author : GaRy delaMer
# Data   : /fs/images/fmods_mods_data/syncdrivelog/syncdrivelog.sqlite
# IPC    : /fs/tmpfs/syncdrivelog/
################################################################################

PATH=/fs/rwdata/dev:/bin:/usr/bin:/sbin:/usr/sbin:/fs/mp/bin:/fs/mp/usr/bin:$PATH
export LD_LIBRARY_PATH="/proc/boot:/lib:/usr/lib:/fs/mp/lib:/fs/mp/usr/lib:/fs/mp/qt5/lib:${LD_LIBRARY_PATH}"

SQLITE_BIN="/fs/mp/usr/bin/sqlite3"
DATA_DIR="/fs/images/fmods_mods_data/syncdrivelog"
DB_PATH="${DATA_DIR}/syncdrivelog.sqlite"
IPC_DIR="/fs/tmpfs/syncdrivelog"
CMD_FILE="${IPC_DIR}/cmd.txt"
STDERR_TMP="${IPC_DIR}/sql_err.tmp"

# Eviter double instance
mkdir -p -- "${DATA_DIR}" "${IPC_DIR}"
if [ -f "${IPC_DIR}/daemon.pid" ]; then
    OLD_PID=$(cat "${IPC_DIR}/daemon.pid" 2>/dev/null)
    if [ -n "${OLD_PID}" ] && kill -0 "${OLD_PID}" 2>/dev/null; then
        exit 0
    fi
fi
echo "$$" > "${IPC_DIR}/daemon.pid"

LAST_REQ_ID="0"
LAST_OK="1"
LAST_MSG="ready"
USB_SIG=""
USB_TICK=0

SLEEP_MODE="sleep"
if command -v usleep >/dev/null 2>&1; then
    SLEEP_MODE="usleep"
fi

pause_loop() {
    if [ "${SLEEP_MODE}" = "usleep" ]; then
        usleep 300000
    else
        sleep 1
    fi
}

sql_esc() {
    printf '%s' "$1" | tr '\r\n\t' '   ' | sed "s/'/''/g"
}

run_sql() {
    _sql_q="$1"
    _raw=$("${SQLITE_BIN}" -cmd ".timeout 3000" "${DB_PATH}" "${_sql_q}" 2>"${STDERR_TMP}")
    _rc=$?
    if [ "${_rc}" -ne 0 ]; then
        _err=$(sed '/^WARNING: attempt to configure SQLite/d' "${STDERR_TMP}" 2>/dev/null | head -n 1)
        LAST_OK="0"
        LAST_MSG="${_err:-sqlite error}"
        return 1
    fi
    if [ -n "${_raw}" ]; then
        printf '%s\n' "${_raw}" | sed '/^WARNING: attempt to configure SQLite/d'
    fi
    return 0
}

run_sql_sep() {
    _sql_q="$1"
    "${SQLITE_BIN}" -cmd ".timeout 3000" -noheader -separator '|' "${DB_PATH}" "${_sql_q}" 2>/dev/null | sed '/^WARNING: attempt to configure SQLite/d'
}

get_today_iso() {
    _sys_y=$(date "+%Y" 2>/dev/null)
    if [ -n "${_sys_y}" ] && [ "${_sys_y}" -ge 2024 ] 2>/dev/null; then
        date "+%Y-%m-%d"
        return
    fi
    _db_d=$(run_sql_sep "SELECT value FROM settings WHERE key='clock_today_iso' LIMIT 1;")
    if [ -n "${_db_d}" ]; then
        printf '%s' "${_db_d}"
    else
        echo "2026-01-01"
    fi
}

get_now_iso() {
    _sys_y=$(date "+%Y" 2>/dev/null)
    if [ -n "${_sys_y}" ] && [ "${_sys_y}" -ge 2024 ] 2>/dev/null; then
        date "+%Y-%m-%d %H:%M"
        return
    fi
    _d=$(get_today_iso)
    _hm=$(date "+%H:%M" 2>/dev/null)
    echo "${_d} ${_hm:-12:00}"
}

init_db() {
    "${SQLITE_BIN}" -cmd ".timeout 3000" "${DB_PATH}" >/dev/null 2>&1 <<'EOSQL'
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = DELETE;
PRAGMA synchronous = NORMAL;

CREATE TABLE IF NOT EXISTS settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS fuel_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    date_iso TEXT NOT NULL,
    odometer_km REAL NOT NULL,
    liters REAL NOT NULL,
    price_per_liter REAL NOT NULL,
    total_cost REAL NOT NULL,
    is_full_tank INTEGER NOT NULL DEFAULT 1,
    missed_previous INTEGER NOT NULL DEFAULT 0,
    fuel_grade TEXT NOT NULL DEFAULT 'SP95-E10',
    note TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS trips (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    start_iso TEXT NOT NULL,
    end_iso TEXT NOT NULL DEFAULT '',
    start_odo REAL NOT NULL DEFAULT 0,
    end_odo REAL NOT NULL DEFAULT 0,
    distance_km REAL NOT NULL,
    duration_min INTEGER NOT NULL DEFAULT 0,
    trip_type TEXT NOT NULL DEFAULT 'Perso',
    fuel_cost_est REAL NOT NULL DEFAULT 0,
    tolls_total REAL NOT NULL DEFAULT 0,
    source TEXT NOT NULL DEFAULT 'manual',
    note TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS trip_expenses (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    trip_id INTEGER NOT NULL,
    category TEXT NOT NULL DEFAULT 'Péage',
    label TEXT NOT NULL DEFAULT '',
    amount REAL NOT NULL,
    FOREIGN KEY(trip_id) REFERENCES trips(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS toll_favorites (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    category TEXT NOT NULL DEFAULT 'Péage',
    label TEXT NOT NULL,
    default_amount REAL NOT NULL,
    use_count INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS maintenance_rules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL DEFAULT 'custom',
    title TEXT NOT NULL,
    interval_km INTEGER NOT NULL DEFAULT 0,
    interval_months INTEGER NOT NULL DEFAULT 0,
    warn_km INTEGER NOT NULL DEFAULT 1000,
    warn_days INTEGER NOT NULL DEFAULT 30,
    last_odo_km REAL NOT NULL DEFAULT 0,
    last_date_iso TEXT NOT NULL DEFAULT '',
    enabled INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS maintenance_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    rule_id INTEGER,
    title TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'Entretien',
    date_iso TEXT NOT NULL,
    odometer_km REAL NOT NULL,
    cost REAL NOT NULL DEFAULT 0,
    provider TEXT NOT NULL DEFAULT 'Garage',
    note TEXT NOT NULL DEFAULT ''
);

INSERT OR IGNORE INTO settings(key, value) VALUES ('vehicle_name', 'Ford SYNC 3');
INSERT OR IGNORE INTO settings(key, value) VALUES ('vin', '');
INSERT OR IGNORE INTO settings(key, value) VALUES ('tank_capacity_l', '52');
INSERT OR IGNORE INTO settings(key, value) VALUES ('unit_distance', 'km');
INSERT OR IGNORE INTO settings(key, value) VALUES ('currency', '€');
INSERT OR IGNORE INTO settings(key, value) VALUES ('default_fuel_grade', 'SP95-E10');
INSERT OR IGNORE INTO settings(key, value) VALUES ('last_odometer_km', '0');
INSERT OR IGNORE INTO settings(key, value) VALUES ('language', 'auto');
INSERT OR IGNORE INTO settings(key, value) VALUES ('csv_separator', ';');
INSERT OR IGNORE INTO settings(key, value) VALUES ('theme_id', 'ford_night');
INSERT OR IGNORE INTO settings(key, value) VALUES ('accent_color', '#2E9BFF');
INSERT OR IGNORE INTO settings(key, value) VALUES ('tile_opacity', '75');
INSERT OR IGNORE INTO settings(key, value) VALUES ('bg_mode', 'transparent');
INSERT OR IGNORE INTO settings(key, value) VALUES ('bg_custom_path', '');
INSERT OR IGNORE INTO settings(key, value) VALUES ('clock_today_iso', '2026-01-01');

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'oil_change', 'Vidange & filtre huile', 15000, 12, 1000, 30, 0, '', 1
WHERE NOT EXISTS (SELECT 1 FROM maintenance_rules);

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'air_cabin_filter', 'Filtres air & habitacle', 30000, 24, 1500, 30, 0, '', 1
WHERE (SELECT COUNT(*) FROM maintenance_rules) = 1;

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'brakes', 'Freins (plaquettes / liquide)', 40000, 24, 2000, 45, 0, '', 1
WHERE (SELECT COUNT(*) FROM maintenance_rules) = 2;

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'tires', 'Pneus & geometrie', 35000, 36, 2000, 45, 0, '', 1
WHERE (SELECT COUNT(*) FROM maintenance_rules) = 3;

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'spark_belts', 'Bougies / courroie', 60000, 48, 2500, 60, 0, '', 1
WHERE (SELECT COUNT(*) FROM maintenance_rules) = 4;

INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled)
SELECT 'tech_inspection', 'Controle technique', 0, 24, 0, 45, 0, '', 1
WHERE (SELECT COUNT(*) FROM maintenance_rules) = 5;
EOSQL
}

gen_settings_json() {
    _tmp="${IPC_DIR}/settings.json.tmp"
    _dst="${IPC_DIR}/settings.json"
    run_sql_sep "SELECT key, value FROM settings ORDER BY key;" | awk -F'|' '
    function jesc(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        gsub(/\t/, " ", s)
        return s
    }
    BEGIN { printf "{\n" }
    {
        if (NR > 1) printf ",\n"
        printf "  \"%s\": \"%s\"", jesc($1), jesc($2)
    }
    END { printf "\n}\n" }
    ' > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
}

gen_fuel_json() {
    _tmp="${IPC_DIR}/fuel.json.tmp"
    _dst="${IPC_DIR}/fuel.json"
    _today=$(get_today_iso)
    _cur_year="${_today%%-*}"

    run_sql_sep "SELECT id, date_iso, odometer_km, liters, price_per_liter, total_cost, is_full_tank, missed_previous, fuel_grade, note FROM fuel_logs ORDER BY odometer_km ASC, date_iso ASC, id ASC;" | awk -F'|' -v cyear="${_cur_year}" '
    function jesc(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        gsub(/\t/, " ", s)
        return s
    }
    BEGIN {
        n = 0
        has_prev_full = 0
        prev_full_odo = 0
        pending_liters = 0
        broken_chain = 0
        sum_l100_liters = 0
        sum_l100_km = 0
        last_l100 = 0
        last_price = 0
        sum_price = 0
        year_liters = 0
        year_cost = 0
        total_liters = 0
        total_cost = 0
    }
    {
        n++
        id[n]     = $1
        dt[n]     = $2
        odo[n]    = $3 + 0
        lit[n]    = $4 + 0
        ppl[n]    = $5 + 0
        cost[n]   = $6 + 0
        full[n]   = $7 + 0
        missed[n] = $8 + 0
        grade[n]  = $9
        note[n]   = $10

        total_liters += lit[n]
        total_cost += cost[n]
        sum_price += ppl[n]
        last_price = ppl[n]
        if (substr(dt[n], 1, 4) == cyear) {
            year_liters += lit[n]
            year_cost += cost[n]
        }

        seg_km[n] = 0
        l100[n] = 0

        if (missed[n] == 1) {
            pending_liters = 0
            broken_chain = 1
        }

        if (has_prev_full == 0 || broken_chain == 1) {
            if (full[n] == 1) {
                has_prev_full = 1
                prev_full_odo = odo[n]
                pending_liters = 0
                broken_chain = 0
            }
        } else {
            pending_liters += lit[n]
            if (full[n] == 1) {
                dkm = odo[n] - prev_full_odo
                if (dkm > 1 && pending_liters > 0) {
                    seg_km[n] = dkm
                    l100[n] = (pending_liters * 100.0) / dkm
                    sum_l100_liters += pending_liters
                    sum_l100_km += dkm
                    last_l100 = l100[n]
                }
                prev_full_odo = odo[n]
                pending_liters = 0
            }
        }
    }
    END {
        avg_l100 = (sum_l100_km > 0) ? (sum_l100_liters * 100.0) / sum_l100_km : 0
        avg_price = (n > 0) ? (sum_price / n) : 0
        cost_per_100 = (avg_l100 > 0 && avg_price > 0) ? (avg_l100 * avg_price) : 0

        printf "{\n"
        printf "  \"stats\": {\n"
        printf "    \"total_fills\": %d,\n", n
        printf "    \"avg_l100\": %.2f,\n", avg_l100
        printf "    \"last_l100\": %.2f,\n", last_l100
        printf "    \"last_price_l\": %.3f,\n", last_price
        printf "    \"avg_price_l\": %.3f,\n", avg_price
        printf "    \"fuel_cost_per_100\": %.2f,\n", cost_per_100
        printf "    \"year_liters\": %.2f,\n", year_liters
        printf "    \"year_cost\": %.2f,\n", year_cost
        printf "    \"total_liters\": %.2f,\n", total_liters
        printf "    \"total_cost\": %.2f\n", total_cost
        printf "  },\n"
        printf "  \"items\": [\n"
        out_count = 0
        for (i = n; i >= 1 && out_count < 80; i--) {
            if (out_count > 0) printf ",\n"
            printf "    {\"id\":%s,\"date_iso\":\"%s\",\"odometer_km\":%.1f,\"liters\":%.2f,\"price_per_liter\":%.3f,\"total_cost\":%.2f,\"is_full_tank\":%d,\"missed_previous\":%d,\"fuel_grade\":\"%s\",\"note\":\"%s\",\"segment_km\":%.1f,\"l_per_100\":%.2f}", \
                id[i], jesc(dt[i]), odo[i], lit[i], ppl[i], cost[i], full[i], missed[i], jesc(grade[i]), jesc(note[i]), seg_km[i], l100[i]
            out_count++
        }
        printf "\n  ]\n}\n"
    }
    ' > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
}

gen_trips_json() {
    _tmp="${IPC_DIR}/trips.json.tmp"
    _dst="${IPC_DIR}/trips.json"
    _today=$(get_today_iso)
    _cur_ym=$(printf '%s' "${_today}" | awk '{print substr($0,1,7)}')
    _cur_y="${_today%%-*}"

    _exp_file="${IPC_DIR}/trip_exp.tmp"
    run_sql_sep "SELECT trip_id, id, category, label, amount FROM trip_expenses ORDER BY trip_id ASC, id ASC;" > "${_exp_file}"

    _fav_file="${IPC_DIR}/toll_fav.tmp"
    run_sql_sep "SELECT id, category, label, default_amount, use_count FROM toll_favorites ORDER BY use_count DESC, id ASC;" > "${_fav_file}"

    run_sql_sep "SELECT id, start_iso, end_iso, start_odo, end_odo, distance_km, duration_min, trip_type, fuel_cost_est, tolls_total, source, note FROM trips ORDER BY start_iso DESC, id DESC LIMIT 80;" | awk -F'|' -v cyear="${_cur_y}" -v cym="${_cur_ym}" -v expf="${_exp_file}" -v favf="${_fav_file}" '
    function jesc(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        gsub(/\t/, " ", s)
        return s
    }
    BEGIN {
        while ((getline line < expf) > 0) {
            split(line, e, "|")
            exp_tid = e[1]
            entry = sprintf("{\"id\":%s,\"category\":\"%s\",\"label\":\"%s\",\"amount\":%.2f}", e[2], jesc(e[3]), jesc(e[4]), e[5] + 0)
            if (exp_json[exp_tid] == "") exp_json[exp_tid] = entry
            else exp_json[exp_tid] = exp_json[exp_tid] "," entry
        }
        close(expf)

        fav_json = ""
        while ((getline line < favf) > 0) {
            split(line, f, "|")
            fentry = sprintf("{\"id\":%s,\"category\":\"%s\",\"label\":\"%s\",\"default_amount\":%.2f,\"use_count\":%d}", f[1], jesc(f[2]), jesc(f[3]), f[4] + 0, f[5] + 0)
            if (fav_json == "") fav_json = fentry
            else fav_json = fav_json "," fentry
        }
        close(favf)

        n = 0
        m_km = 0; m_fuel = 0; m_tolls = 0; m_count = 0
        y_km = 0; y_fuel = 0; y_tolls = 0; y_count = 0
    }
    {
        n++
        tid[n]  = $1
        s_dt[n] = $2
        e_dt[n] = $3
        s_od[n] = $4 + 0
        e_od[n] = $5 + 0
        dist[n] = $6 + 0
        dur[n]  = $7 + 0
        ttyp[n] = $8
        fcst[n] = $9 + 0
        tol[n]  = $10 + 0
        src[n]  = $11
        nte[n]  = $12

        if (substr(s_dt[n], 1, 7) == cym) {
            m_km += dist[n]; m_fuel += fcst[n]; m_tolls += tol[n]; m_count++
        }
        if (substr(s_dt[n], 1, 4) == cyear) {
            y_km += dist[n]; y_fuel += fcst[n]; y_tolls += tol[n]; y_count++
        }
    }
    END {
        printf "{\n"
        printf "  \"stats\": {\n"
        printf "    \"month_count\": %d,\n", m_count
        printf "    \"month_km\": %.1f,\n", m_km
        printf "    \"month_fuel_cost\": %.2f,\n", m_fuel
        printf "    \"month_tolls_cost\": %.2f,\n", m_tolls
        printf "    \"month_total_cost\": %.2f,\n", (m_fuel + m_tolls)
        printf "    \"year_count\": %d,\n", y_count
        printf "    \"year_km\": %.1f,\n", y_km
        printf "    \"year_fuel_cost\": %.2f,\n", y_fuel
        printf "    \"year_tolls_cost\": %.2f,\n", y_tolls
        printf "    \"year_total_cost\": %.2f\n", (y_fuel + y_tolls)
        printf "  },\n"
        printf "  \"toll_favorites\": [%s],\n", fav_json
        printf "  \"items\": [\n"
        for (i = 1; i <= n; i++) {
            if (i > 1) printf ",\n"
            ex = exp_json[tid[i]]
            printf "    {\"id\":%s,\"start_iso\":\"%s\",\"end_iso\":\"%s\",\"start_odo\":%.1f,\"end_odo\":%.1f,\"distance_km\":%.1f,\"duration_min\":%d,\"trip_type\":\"%s\",\"fuel_cost_est\":%.2f,\"tolls_total\":%.2f,\"total_cost\":%.2f,\"source\":\"%s\",\"note\":\"%s\",\"expenses\":[%s]}", \
                tid[i], jesc(s_dt[i]), jesc(e_dt[i]), s_od[i], e_od[i], dist[i], dur[i], jesc(ttyp[i]), fcst[i], tol[i], (fcst[i] + tol[i]), jesc(src[i]), jesc(nte[i]), ex
        }
        printf "\n  ]\n}\n"
    }
    ' > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
    rm -f -- "${_exp_file}" "${_fav_file}" 2>/dev/null
}

gen_maintenance_json() {
    _tmp="${IPC_DIR}/maintenance.json.tmp"
    _dst="${IPC_DIR}/maintenance.json"
    _today=$(get_today_iso)
    _cur_y="${_today%%-*}"
    _cur_odo=$(run_sql_sep "SELECT value FROM settings WHERE key='last_odometer_km' LIMIT 1;")
    [ -z "${_cur_odo}" ] && _cur_odo="0"

    _rules_file="${IPC_DIR}/m_rules.tmp"
    run_sql_sep "
    SELECT
        id, code, title, interval_km, interval_months, warn_km, warn_days,
        last_odo_km, last_date_iso, enabled,
        CASE WHEN interval_km > 0 AND last_odo_km > 0 THEN (last_odo_km + interval_km) ELSE 0 END AS next_odo,
        CASE WHEN interval_km > 0 AND last_odo_km > 0 THEN CAST((last_odo_km + interval_km) - ${_cur_odo} AS INTEGER) ELSE 999999 END AS rem_km,
        CASE WHEN interval_months > 0 AND length(last_date_iso) >= 10 THEN date(last_date_iso, '+' || interval_months || ' months') ELSE '' END AS next_date,
        CASE WHEN interval_months > 0 AND length(last_date_iso) >= 10 THEN CAST(julianday(date(last_date_iso, '+' || interval_months || ' months')) - julianday('${_today}') AS INTEGER) ELSE 999999 END AS rem_days
    FROM maintenance_rules
    ORDER BY enabled DESC, id ASC;
    " > "${_rules_file}"

    run_sql_sep "SELECT id, COALESCE(rule_id, 0), title, category, date_iso, odometer_km, cost, provider, note FROM maintenance_history ORDER BY date_iso DESC, id DESC LIMIT 100;" | awk -F'|' -v cyear="${_cur_y}" -v rf="${_rules_file}" '
    function jesc(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        gsub(/\t/, " ", s)
        return s
    }
    BEGIN {
        r_count = 0
        overdue_cnt = 0
        warn_cnt = 0
        ok_cnt = 0
        unset_cnt = 0
        rules_json = ""

        while ((getline line < rf) > 0) {
            split(line, r, "|")
            r_count++
            rid   = r[1]
            rcode = r[2]
            rtit  = r[3]
            ikm   = r[4] + 0
            imo   = r[5] + 0
            wkm   = r[6] + 0
            wda   = r[7] + 0
            lodo  = r[8] + 0
            ldt   = r[9]
            en    = r[10] + 0
            nodo  = r[11] + 0
            rkm   = r[12] + 0
            ndt   = r[13]
            rda   = r[14] + 0

            st = "OK"
            if (en == 0) {
                st = "DISABLED"
            } else if ((ikm > 0 && lodo <= 0) && (imo > 0 && ldt == "")) {
                st = "UNSET"
                unset_cnt++
            } else if ((ikm > 0 && lodo <= 0 && imo == 0) || (imo > 0 && ldt == "" && ikm == 0)) {
                st = "UNSET"
                unset_cnt++
            } else {
                is_ov = 0
                is_wn = 0
                if (ikm > 0 && lodo > 0) {
                    if (rkm <= 0) is_ov = 1
                    else if (rkm <= wkm) is_wn = 1
                }
                if (imo > 0 && ldt != "") {
                    if (rda <= 0) is_ov = 1
                    else if (rda <= wda) is_wn = 1
                }
                if (is_ov) { st = "OVERDUE"; overdue_cnt++ }
                else if (is_wn) { st = "WARNING"; warn_cnt++ }
                else { st = "OK"; ok_cnt++ }
            }

            rentry = sprintf("{\"id\":%s,\"code\":\"%s\",\"title\":\"%s\",\"interval_km\":%d,\"interval_months\":%d,\"warn_km\":%d,\"warn_days\":%d,\"last_odo_km\":%.1f,\"last_date_iso\":\"%s\",\"enabled\":%d,\"next_odo\":%.1f,\"remaining_km\":%d,\"next_date\":\"%s\",\"remaining_days\":%d,\"status\":\"%s\"}", \
                rid, jesc(rcode), jesc(rtit), ikm, imo, wkm, wda, lodo, jesc(ldt), en, nodo, rkm, jesc(ndt), rda, st)
            if (rules_json == "") rules_json = rentry
            else rules_json = rules_json "," rentry
        }
        close(rf)

        h_count = 0
        year_cost = 0
        total_cost = 0
    }
    {
        h_count++
        hid[h_count]  = $1
        hrid[h_count] = $2 + 0
        htit[h_count] = $3
        hcat[h_count] = $4
        hdt[h_count]  = $5
        hodo[h_count] = $6 + 0
        hcst[h_count] = $7 + 0
        hprv[h_count] = $8
        hnte[h_count] = $9

        total_cost += hcst[h_count]
        if (substr(hdt[h_count], 1, 4) == cyear) year_cost += hcst[h_count]
    }
    END {
        printf "{\n"
        printf "  \"stats\": {\n"
        printf "    \"overdue_count\": %d,\n", overdue_cnt
        printf "    \"warning_count\": %d,\n", warn_cnt
        printf "    \"ok_count\": %d,\n", ok_cnt
        printf "    \"unset_count\": %d,\n", unset_cnt
        printf "    \"year_cost\": %.2f,\n", year_cost
        printf "    \"total_cost\": %.2f,\n", total_cost
        printf "    \"history_count\": %d\n", h_count
        printf "  },\n"
        printf "  \"rules\": [%s],\n", rules_json
        printf "  \"history\": [\n"
        for (i = 1; i <= h_count; i++) {
            if (i > 1) printf ",\n"
            printf "    {\"id\":%s,\"rule_id\":%d,\"title\":\"%s\",\"category\":\"%s\",\"date_iso\":\"%s\",\"odometer_km\":%.1f,\"cost\":%.2f,\"provider\":\"%s\",\"note\":\"%s\"}", \
                hid[i], hrid[i], jesc(htit[i]), jesc(hcat[i]), jesc(hdt[i]), hodo[i], hcst[i], jesc(hprv[i]), jesc(hnte[i])
        }
        printf "\n  ]\n}\n"
    }
    ' > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
    rm -f -- "${_rules_file}" 2>/dev/null
}

gen_dashboard_json() {
    _tmp="${IPC_DIR}/dashboard.json.tmp"
    _dst="${IPC_DIR}/dashboard.json"
    _cur_odo=$(run_sql_sep "SELECT value FROM settings WHERE key='last_odometer_km' LIMIT 1;")
    _vname=$(run_sql_sep "SELECT value FROM settings WHERE key='vehicle_name' LIMIT 1;")
    _curr=$(run_sql_sep "SELECT value FROM settings WHERE key='currency' LIMIT 1;")
    _udist=$(run_sql_sep "SELECT value FROM settings WHERE key='unit_distance' LIMIT 1;")
    _today=$(get_today_iso)

    awk -v odo="${_cur_odo:-0}" -v vname="${_vname:-Ford SYNC 3}" -v curr="${_curr:-€}" -v udist="${_udist:-km}" -v today="${_today}" '
    function jesc(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        return s
    }
    BEGIN {
        printf "{\n"
        printf "  \"today_iso\": \"%s\",\n", jesc(today)
        printf "  \"vehicle_name\": \"%s\",\n", jesc(vname)
        printf "  \"odometer_km\": %.1f,\n", (odo + 0)
        printf "  \"currency\": \"%s\",\n", jesc(curr)
        printf "  \"unit_distance\": \"%s\"\n", jesc(udist)
        printf "}\n"
    }
    ' > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
}

gen_usb_status_json() {
    _force="$1"
    _sig=""
    _entries=""
    _backups=""
    _images=""

    for _u in usb0 usb1 usb2 usb3; do
        _mp="/fs/${_u}"
        if [ -d "${_mp}" ]; then
            _df_line=$(df -k "${_mp}" 2>/dev/null | awk 'NR==2 {print}')
            if [ -n "${_df_line}" ]; then
                _avail_kb=$(printf '%s' "${_df_line}" | awk '{for(i=1;i<=NF;i++){if($i ~ /%$/ && i>=2){print $(i-1); exit}}}')
                [ -z "${_avail_kb}" ] && _avail_kb="0"
                _avail_mb=$((_avail_kb / 1024))
                _sig="${_sig}${_u}:${_avail_mb};"
                _e="{\"name\":\"${_u}\",\"path\":\"${_mp}\",\"free_mb\":${_avail_mb}}"
                if [ -z "${_entries}" ]; then _entries="${_e}"; else _entries="${_entries},${_e}"; fi

                for _bf in "${_mp}"/SyncDriveLog_Backup*.sqlite "${_mp}"/syncdrivelog*.sqlite; do
                    if [ -f "${_bf}" ]; then
                        _bname="${_bf##*/}"
                        _be="{\"label\":\"${_u}/${_bname}\",\"path\":\"${_bf}\"}"
                        if [ -z "${_backups}" ]; then _backups="${_be}"; else _backups="${_backups},${_be}"; fi
                    fi
                done

                for _im in "${_mp}"/*.png "${_mp}"/*.jpg "${_mp}"/*.jpeg "${_mp}"/SyncDriveLog/*.png "${_mp}"/SyncDriveLog/*.jpg; do
                    if [ -f "${_im}" ]; then
                        _iname="${_im##*/}"
                        _ie="{\"label\":\"${_u}/${_iname}\",\"path\":\"${_im}\"}"
                        if [ -z "${_images}" ]; then _images="${_ie}"; else _images="${_images},${_ie}"; fi
                    fi
                done
            fi
        fi
    done

    if [ "${_force}" != "1" ] && [ "${_sig}" = "${USB_SIG}" ]; then
        return
    fi
    USB_SIG="${_sig}"

    _tmp="${IPC_DIR}/usb_status.json.tmp"
    _dst="${IPC_DIR}/usb_status.json"
    printf '{\n  "drives": [%s],\n  "backups": [%s],\n  "images": [%s]\n}\n' "${_entries}" "${_backups}" "${_images}" > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
}

gen_status_json() {
    _tmp="${IPC_DIR}/status.json.tmp"
    _dst="${IPC_DIR}/status.json"
    _ver=$("${SQLITE_BIN}" -version 2>/dev/null | sed '/^WARNING: attempt to configure SQLite/d' | awk '{print $1; exit}')
    _today=$(get_today_iso)
    _esc_msg=$(printf '%s' "${LAST_MSG}" | sed 's/\\/\\\\/g; s/"/\\"/g')
    printf '{\n  "daemon_ok": true,\n  "sqlite_version": "%s",\n  "last_req_id": "%s",\n  "last_ok": %s,\n  "last_msg": "%s",\n  "today_iso": "%s"\n}\n' \
        "${_ver:-3.24.0}" "${LAST_REQ_ID}" "$( [ "${LAST_OK}" = "1" ] && echo "true" || echo "false" )" "${_esc_msg}" "${_today}" > "${_tmp}" && mv -f "${_tmp}" "${_dst}"
}

gen_all_json() {
    gen_settings_json
    gen_fuel_json
    gen_trips_json
    gen_maintenance_json
    gen_dashboard_json
    gen_usb_status_json 1
    gen_status_json
}

estimate_trip_fuel_cost() {
    _dist="$1"
    run_sql_sep "SELECT odometer_km, liters, is_full_tank, missed_previous, price_per_liter FROM fuel_logs ORDER BY odometer_km ASC, date_iso ASC, id ASC;" | awk -F'|' -v d="${_dist}" '
    BEGIN { has_f=0; p_odo=0; pend=0; brk=0; s_l=0; s_k=0; lp=0 }
    {
        odo=$1+0; lit=$2+0; ful=$3+0; mis=$4+0; lp=$5+0
        if (mis==1) { pend=0; brk=1 }
        if (has_f==0 || brk==1) {
            if (ful==1) { has_f=1; p_odo=odo; pend=0; brk=0 }
        } else {
            pend += lit
            if (ful==1) {
                dk = odo - p_odo
                if (dk > 1 && pend > 0) { s_l += pend; s_k += dk }
                p_odo = odo; pend = 0
            }
        }
    }
    END {
        avg = (s_k > 0) ? (s_l * 100.0 / s_k) : 0
        est = (avg > 0 && lp > 0 && d > 0) ? ((avg / 100.0) * d * lp) : 0
        printf "%.2f", est
    }'
}

update_last_odo_if_higher() {
    _new_odo="$1"
    _cur=$(run_sql_sep "SELECT value FROM settings WHERE key='last_odometer_km' LIMIT 1;")
    _higher=$(awk -v a="${_new_odo:-0}" -v b="${_cur:-0}" 'BEGIN { print (a+0 > b+0) ? 1 : 0 }')
    if [ "${_higher}" = "1" ]; then
        run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('last_odometer_km', '${_new_odo}');"
    fi
}

process_command() {
    _line="$1"
    [ -z "${_line}" ] && return

    LAST_REQ_ID=$(printf '%s' "${_line}" | awk -F'|' '{print $1}')
    _act=$(printf '%s' "${_line}" | awk -F'|' '{print $2}')
    LAST_OK="1"
    LAST_MSG="ok"

    case "${_act}" in
        PING|REFRESH)
            gen_all_json
            return
            ;;

        SET_SETTING)
            _k=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            _v=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            if [ -n "${_k}" ]; then
                run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('${_k}', '${_v}');"
                gen_settings_json
                gen_dashboard_json
                [ "${_k}" = "last_odometer_km" ] && gen_maintenance_json
            fi
            ;;

        SET_VIN_IF_EMPTY)
            _vin=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            if [ -n "${_vin}" ]; then
                _cur_vin=$(run_sql_sep "SELECT value FROM settings WHERE key='vin' LIMIT 1;")
                if [ -z "${_cur_vin}" ]; then
                    run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('vin', '${_vin}');"
                    gen_settings_json
                fi
            fi
            ;;

        SET_CLOCK)
            _dt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            if [ -n "${_dt}" ]; then
                run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('clock_today_iso', '${_dt}');"
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        ADD_FUEL)
            _dt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            [ -z "${_dt}" ] && _dt=$(get_now_iso)
            _odo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $4+0}')
            _lit=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.2f", $5+0}')
            _ppl=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.3f", $6+0}')
            _tot=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.2f", $7+0}')
            _ful=$(printf '%s' "${_line}" | awk -F'|' '{print ($8+0==1)?1:0}')
            _mis=$(printf '%s' "${_line}" | awk -F'|' '{print ($9+0==1)?1:0}')
            _grd=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $10}')")
            _nte=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $11}')")
            [ -z "${_grd}" ] && _grd="SP95-E10"

            if run_sql "INSERT INTO fuel_logs(date_iso, odometer_km, liters, price_per_liter, total_cost, is_full_tank, missed_previous, fuel_grade, note) VALUES ('${_dt}', ${_odo}, ${_lit}, ${_ppl}, ${_tot}, ${_ful}, ${_mis}, '${_grd}', '${_nte}');"; then
                update_last_odo_if_higher "${_odo}"
                gen_fuel_json
                gen_settings_json
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        DEL_FUEL)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "DELETE FROM fuel_logs WHERE id=${_id};"
                gen_fuel_json
                gen_dashboard_json
            fi
            ;;

        ADD_TRIP)
            _sdt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            _edt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            [ -z "${_sdt}" ] && _sdt=$(get_now_iso)
            [ -z "${_edt}" ] && _edt="${_sdt}"
            _sodo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $5+0}')
            _eodo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $6+0}')
            _dist=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $7+0}')
            _dur=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $8+0}')
            _ttyp=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $9}')")
            _src=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $10}')")
            _nte=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $11}')")
            _exp_raw=$(printf '%s' "${_line}" | awk -F'|' '{print $12}')
            [ -z "${_ttyp}" ] && _ttyp="Perso"
            [ -z "${_src}" ] && _src="manual"

            _fcost=$(estimate_trip_fuel_cost "${_dist}")
            _new_tid=$(run_sql_sep "INSERT INTO trips(start_iso, end_iso, start_odo, end_odo, distance_km, duration_min, trip_type, fuel_cost_est, tolls_total, source, note) VALUES ('${_sdt}', '${_edt}', ${_sodo}, ${_eodo}, ${_dist}, ${_dur}, '${_ttyp}', ${_fcost}, 0, '${_src}', '${_nte}'); SELECT last_insert_rowid();")

            if [ -n "${_new_tid}" ] && [ "${_new_tid}" -gt 0 ] 2>/dev/null; then
                if [ -n "${_exp_raw}" ]; then
                    _exp_sql=$(printf '%s' "${_exp_raw}" | awk -F';' -v tid="${_new_tid}" '
                    function esc(s,   r) { r = s; gsub(q, q q, r); return r }
                    BEGIN { q = sprintf("%c", 39) }
                    {
                        for (i = 1; i <= NF; i++) {
                            if ($i == "") continue
                            split($i, p, "~")
                            amt = p[3] + 0
                            if (amt > 0) {
                                printf "INSERT INTO trip_expenses(trip_id, category, label, amount) VALUES (%d, %s%s%s, %s%s%s, %.2f);\n", tid, q, esc(p[1]), q, q, esc(p[2]), q, amt
                                printf "UPDATE toll_favorites SET use_count = use_count + 1 WHERE label = %s%s%s;\n", q, esc(p[2]), q
                            }
                        }
                    }')
                    if [ -n "${_exp_sql}" ]; then
                        run_sql "BEGIN; ${_exp_sql} UPDATE trips SET tolls_total = COALESCE((SELECT SUM(amount) FROM trip_expenses WHERE trip_id=${_new_tid}), 0) WHERE id=${_new_tid}; COMMIT;"
                    fi
                fi
                update_last_odo_if_higher "${_eodo}"
                gen_trips_json
                gen_settings_json
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        ADD_TRIP_EXPENSE)
            _tid=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            _cat=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            _lbl=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $5}')")
            _amt=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.2f", $6+0}')
            if [ "${_tid}" -gt 0 ]; then
                run_sql "BEGIN; INSERT INTO trip_expenses(trip_id, category, label, amount) VALUES (${_tid}, '${_cat}', '${_lbl}', ${_amt}); UPDATE trips SET tolls_total = COALESCE((SELECT SUM(amount) FROM trip_expenses WHERE trip_id=${_tid}), 0) WHERE id=${_tid}; COMMIT;"
                gen_trips_json
                gen_dashboard_json
            fi
            ;;

        DEL_TRIP)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "PRAGMA foreign_keys = ON; DELETE FROM trips WHERE id=${_id};"
                gen_trips_json
                gen_dashboard_json
            fi
            ;;

        ADD_TOLL_FAV)
            _cat=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            _lbl=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            _amt=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.2f", $5+0}')
            if [ -n "${_lbl}" ]; then
                run_sql "INSERT INTO toll_favorites(category, label, default_amount, use_count) VALUES ('${_cat}', '${_lbl}', ${_amt}, 1);"
                gen_trips_json
            fi
            ;;

        DEL_TOLL_FAV)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "DELETE FROM toll_favorites WHERE id=${_id};"
                gen_trips_json
            fi
            ;;

        ADD_MAINT_RULE)
            _tit=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $3}')")
            _ikm=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $4+0}')
            _imo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $5+0}')
            _wkm=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $6+0}')
            _wda=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $7+0}')
            _lodo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $8+0}')
            _ldt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $9}')")
            _en=$(printf '%s' "${_line}" | awk -F'|' '{print ($10+0==0)?0:1}')
            if [ -n "${_tit}" ]; then
                run_sql "INSERT INTO maintenance_rules(code, title, interval_km, interval_months, warn_km, warn_days, last_odo_km, last_date_iso, enabled) VALUES ('custom', '${_tit}', ${_ikm}, ${_imo}, ${_wkm}, ${_wda}, ${_lodo}, '${_ldt}', ${_en});"
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        UPD_MAINT_RULE)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            _tit=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            _ikm=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $5+0}')
            _imo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $6+0}')
            _wkm=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $7+0}')
            _wda=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $8+0}')
            _lodo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $9+0}')
            _ldt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $10}')")
            _en=$(printf '%s' "${_line}" | awk -F'|' '{print ($11+0==0)?0:1}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "UPDATE maintenance_rules SET title='${_tit}', interval_km=${_ikm}, interval_months=${_imo}, warn_km=${_wkm}, warn_days=${_wda}, last_odo_km=${_lodo}, last_date_iso='${_ldt}', enabled=${_en} WHERE id=${_id};"
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        DEL_MAINT_RULE)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "DELETE FROM maintenance_rules WHERE id=${_id};"
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        ADD_MAINT_HIST)
            _rid=$(printf '%s' "${_line}" | awk -F'|' '{printf "%d", $3+0}')
            _tit=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $4}')")
            _cat=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $5}')")
            _dt=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $6}')")
            [ -z "${_dt}" ] && _dt=$(get_today_iso)
            _odo=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.1f", $7+0}')
            _cst=$(printf '%s' "${_line}" | awk -F'|' '{printf "%.2f", $8+0}')
            _prv=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $9}')")
            _nte=$(sql_esc "$(printf '%s' "${_line}" | awk -F'|' '{print $10}')")
            [ -z "${_cat}" ] && _cat="Entretien"

            _rid_sql="NULL"
            [ "${_rid}" -gt 0 ] && _rid_sql="${_rid}"
            if run_sql "INSERT INTO maintenance_history(rule_id, title, category, date_iso, odometer_km, cost, provider, note) VALUES (${_rid_sql}, '${_tit}', '${_cat}', '${_dt}', ${_odo}, ${_cst}, '${_prv}', '${_nte}');"; then
                if [ "${_rid}" -gt 0 ]; then
                    run_sql "UPDATE maintenance_rules SET last_odo_km=${_odo}, last_date_iso='${_dt}', enabled=1 WHERE id=${_rid};"
                fi
                update_last_odo_if_higher "${_odo}"
                gen_maintenance_json
                gen_settings_json
                gen_dashboard_json
            fi
            ;;

        DEL_MAINT_HIST)
            _id=$(printf '%s' "${_line}" | awk -F'|' '{print $3+0}')
            if [ "${_id}" -gt 0 ]; then
                run_sql "DELETE FROM maintenance_history WHERE id=${_id};"
                gen_maintenance_json
                gen_dashboard_json
            fi
            ;;

        EXPORT_CSV)
            _usb=$(printf '%s' "${_line}" | awk -F'|' '{print $3}')
            [ -z "${_usb}" ] && _usb="/fs/usb0"
            if [ ! -d "${_usb}" ]; then
                LAST_OK="0"; LAST_MSG="USB not mounted"
            else
                _sep=$(run_sql_sep "SELECT value FROM settings WHERE key='csv_separator' LIMIT 1;")
                [ -z "${_sep}" ] && _sep=";"
                _stamp=$(get_today_iso | tr -d '-')
                _edir="${_usb}/SyncDriveLog_Export_${_stamp}"
                mkdir -p -- "${_edir}"

                for _tbl in fuel_logs trips trip_expenses maintenance_rules maintenance_history; do
                    _csv="${_edir}/${_tbl}.csv"
                    printf '\357\273\277' > "${_csv}"
                    "${SQLITE_BIN}" -cmd ".timeout 3000" -header -csv -separator "${_sep}" "${DB_PATH}" "SELECT * FROM ${_tbl};" 2>/dev/null | sed '/^WARNING: attempt to configure SQLite/d' >> "${_csv}"
                done
                sync
                LAST_MSG="exported:${_edir}"
                gen_usb_status_json 1
            fi
            ;;

        BACKUP_DB)
            _usb=$(printf '%s' "${_line}" | awk -F'|' '{print $3}')
            [ -z "${_usb}" ] && _usb="/fs/usb0"
            if [ ! -d "${_usb}" ]; then
                LAST_OK="0"; LAST_MSG="USB not mounted"
            else
                _stamp=$(get_today_iso | tr -d '-')
                _bfile="${_usb}/SyncDriveLog_Backup_${_stamp}.sqlite"
                "${SQLITE_BIN}" -cmd ".timeout 3000" "${DB_PATH}" ".backup '${_bfile}'" >/dev/null 2>&1
                if [ -f "${_bfile}" ]; then
                    sync
                    LAST_MSG="backup:${_bfile}"
                    gen_usb_status_json 1
                else
                    LAST_OK="0"; LAST_MSG="backup failed"
                fi
            fi
            ;;

        RESTORE_DB)
            _src=$(printf '%s' "${_line}" | awk -F'|' '{print $3}')
            if [ ! -f "${_src}" ]; then
                LAST_OK="0"; LAST_MSG="file not found"
            else
                _chk=$("${SQLITE_BIN}" "${_src}" "PRAGMA integrity_check;" 2>/dev/null | sed '/^WARNING: attempt to configure SQLite/d' | head -n 1)
                if [ "${_chk}" != "ok" ]; then
                    LAST_OK="0"; LAST_MSG="invalid sqlite file"
                else
                    cp -f -- "${DB_PATH}" "${DATA_DIR}/syncdrivelog_pre_restore.sqlite" 2>/dev/null || true
                    cp -f -- "${_src}" "${DB_PATH}.tmp" && mv -f -- "${DB_PATH}.tmp" "${DB_PATH}"
                    init_db
                    sync
                    LAST_MSG="restored"
                    gen_all_json
                fi
            fi
            ;;

        IMPORT_BG)
            _src=$(printf '%s' "${_line}" | awk -F'|' '{print $3}')
            if [ ! -f "${_src}" ]; then
                LAST_OK="0"; LAST_MSG="image not found"
            else
                _ext=$(printf '%s' "${_src##*.}" | tr 'A-Z' 'a-z')
                [ "${_ext}" != "jpg" ] && [ "${_ext}" != "jpeg" ] && _ext="png"
                rm -f -- "${DATA_DIR}/custom_bg.png" "${DATA_DIR}/custom_bg.jpg" "${DATA_DIR}/custom_bg.jpeg" 2>/dev/null || true
                _dst_bg="${DATA_DIR}/custom_bg.${_ext}"
                cp -f -- "${_src}" "${_dst_bg}"
                run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('bg_mode', 'custom_usb');"
                run_sql "INSERT OR REPLACE INTO settings(key, value) VALUES ('bg_custom_path', 'file://${_dst_bg}');"
                gen_settings_json
                LAST_MSG="bg_imported"
            fi
            ;;

        RESET_DB)
            cp -f -- "${DB_PATH}" "${DATA_DIR}/syncdrivelog_pre_reset.sqlite" 2>/dev/null || true
            rm -f -- "${DB_PATH}"
            init_db
            gen_all_json
            LAST_MSG="reset_done"
            ;;

        *)
            LAST_OK="0"
            LAST_MSG="unknown action: ${_act}"
            ;;
    esac

    gen_status_json
}

init_db
gen_all_json

while true; do
    if [ -f "${CMD_FILE}" ]; then
        _cmd_line=$(head -n 1 "${CMD_FILE}" 2>/dev/null)
        rm -f -- "${CMD_FILE}" 2>/dev/null || true
        if [ -n "${_cmd_line}" ]; then
            process_command "${_cmd_line}"
        fi
    fi

    USB_TICK=$((USB_TICK + 1))
    if [ "${USB_TICK}" -ge 5 ]; then
        USB_TICK=0
        gen_usb_status_json 0
    fi

    pause_loop
done
