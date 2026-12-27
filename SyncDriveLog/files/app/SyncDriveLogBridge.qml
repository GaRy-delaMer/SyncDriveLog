import QtQuick 2.6
import AL2HMIBridge 1.0 as AL2HMIBridge

Item {
    id: bridge
    width: 0; height: 0; visible: false

    readonly property string systemLocale: safeStr(function() { return AL2HMIBridge.globalSource.systemLocale; }, "fr_FR")
    readonly property string vin: safeStr(function() { return AL2HMIBridge.bezelDiagnosticsSource.apimVIN; }, "")
    readonly property bool useKilometers: safeBool(function() {
        return AL2HMIBridge.globalSource.distanceUnit === AL2HMIBridge.GlobalSource.Kilometers;
    }, true)
    readonly property real vehicleSpeedKmh: safeNum(function() { return AL2HMIBridge.globalSource.vehicleSpeed; }, 0)
    readonly property int ignitionStatus: safeNum(function() { return AL2HMIBridge.globalSource.vehicleIgnitionStatus; }, 0)
    readonly property bool isIgnitionRun: safeBool(function() {
        return AL2HMIBridge.globalSource.vehicleIgnitionStatus === AL2HMIBridge.GlobalSource.VehicleIgnitionStatus_Run;
    }, false)
    readonly property bool drivingRestricted: safeBool(function() {
        return AL2HMIBridge.globalSource.driverRestrictionsGeneralAppsActive;
    }, false)

    readonly property bool outsideTempAvailable: safeBool(function() {
        return AL2HMIBridge.climateSource.outsideAirTemperatureAvailable;
    }, false)
    readonly property real outsideTemp: safeNum(function() {
        return AL2HMIBridge.climateSource.outsideAirTemperature;
    }, 0)

    readonly property real fuelLevelPct: safeNum(function() {
        return AL2HMIBridge.powerFlowSource.fuelLevel;
    }, 0)

    readonly property string gpsUtcDate: safeStr(function() { return AL2HMIBridge.navSource.gpsUTCDate; }, "")
    readonly property int gpsFixType: safeNum(function() { return AL2HMIBridge.navSource.gpsFixType; }, 0)
    readonly property real gpsLat: safeNum(function() { return AL2HMIBridge.navSource.gpsLatitude; }, 0)
    readonly property real gpsLon: safeNum(function() { return AL2HMIBridge.navSource.gpsLongitude; }, 0)

    // Suivi trajet en direct (actif quand l'utilisateur demarre un trajet)
    property bool liveTripActive: false
    property real liveStartOdo: 0
    property real liveDistanceKm: 0
    property int liveElapsedSec: 0
    property string liveStartIso: ""
    property real _prevLat: 0
    property real _prevLon: 0
    property bool _hasPrevGps: false

    function safeStr(fn, defVal) { try { var v = fn(); return (v !== undefined && v !== null) ? String(v) : defVal; } catch (e) { return defVal; } }
    function safeNum(fn, defVal) { try { var v = Number(fn()); return isNaN(v) ? defVal : v; } catch (e) { return defVal; } }
    function safeBool(fn, defVal) { try { return Boolean(fn()); } catch (e) { return defVal; } }

    function startLiveTrip(startOdo, nowIso) {
        liveStartOdo = startOdo;
        liveDistanceKm = 0;
        liveElapsedSec = 0;
        liveStartIso = nowIso;
        _hasPrevGps = false;
        liveTripActive = true;
    }

    function stopLiveTrip() {
        liveTripActive = false;
    }

    function haversineKm(lat1, lon1, lat2, lon2) {
        var R = 6371.0;
        var toRad = Math.PI / 180.0;
        var dLat = (lat2 - lat1) * toRad;
        var dLon = (lon2 - lon1) * toRad;
        var a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
                Math.cos(lat1 * toRad) * Math.cos(lat2 * toRad) *
                Math.sin(dLon / 2) * Math.sin(dLon / 2);
        var c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return R * c;
    }

    Timer {
        interval: 1000
        running: bridge.liveTripActive
        repeat: true
        onTriggered: {
            bridge.liveElapsedSec += 1;
            if (bridge.gpsFixType >= 2 && (bridge.gpsLat !== 0 || bridge.gpsLon !== 0)) {
                if (bridge._hasPrevGps) {
                    var step = bridge.haversineKm(bridge._prevLat, bridge._prevLon, bridge.gpsLat, bridge.gpsLon);
                    if (step > 0.003 && step < 0.5) {
                        bridge.liveDistanceKm += step;
                    }
                }
                bridge._prevLat = bridge.gpsLat;
                bridge._prevLon = bridge.gpsLon;
                bridge._hasPrevGps = true;
            } else if (bridge.vehicleSpeedKmh > 0) {
                bridge.liveDistanceKm += (bridge.vehicleSpeedKmh / 3600.0);
            }
        }
    }
}
