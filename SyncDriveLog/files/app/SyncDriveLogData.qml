import QtQuick 2.6

Item {
    id: dataMgr
    width: 0; height: 0; visible: false

    property var cfg: null

    property var statusData: ({ "daemon_ok": false, "sqlite_version": "", "last_req_id": "0", "last_ok": true, "last_msg": "", "today_iso": "" })
    property var settingsData: ({})
    property var dashboardData: ({ "odometer_km": 0, "vehicle_name": "Ford SYNC 3", "currency": "€", "unit_distance": "km", "today_iso": "" })
    property var fuelData: ({ "stats": {}, "items": [] })
    property var tripsData: ({ "stats": {}, "toll_favorites": [], "items": [] })
    property var maintData: ({ "stats": {}, "rules": [], "history": [] })
    property var usbData: ({ "drives": [], "backups": [], "images": [] })

    property bool busy: _inFlightReqId !== "" || _queue.length > 0
    property var _queue: []
    property string _inFlightReqId: ""
    property int _inFlightTicks: 0
    property int _reqSeq: 1

    signal commandFinished(string reqId, bool ok, string msg)
    signal dataUpdated()

    function cleanField(val) {
        if (val === undefined || val === null) return "";
        return String(val).replace(/\|/g, "/").replace(/[\r\n\t]+/g, " ");
    }

    function sendCommand(action, argsArray) {
        var reqId = "q" + (_reqSeq++);
        var parts = [reqId, action];
        if (argsArray) {
            for (var i = 0; i < argsArray.length; i++) {
                parts.push(cleanField(argsArray[i]));
            }
        }
        _queue.push({ id: reqId, line: parts.join("|") });
        _pumpQueue();
        return reqId;
    }

    function _pumpQueue() {
        if (!cfg || _inFlightReqId !== "" || _queue.length === 0) return;
        var item = _queue.shift();
        _inFlightReqId = item.id;
        _inFlightTicks = 0;

        var xhr = new XMLHttpRequest();
        xhr.open("PUT", cfg.cmdUrl, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                pollTimer.interval = 350;
            }
        };
        xhr.send(item.line + "\n");
    }

    function refreshAll() {
        if (!cfg) return;
        _readJson(cfg.statusUrl, function(obj) {
            statusData = obj;
            if (_inFlightReqId !== "" && obj.last_req_id === _inFlightReqId) {
                var finishedId = _inFlightReqId;
                _inFlightReqId = "";
                pollTimer.interval = 1500;
                _reloadDomainFiles();
                commandFinished(finishedId, Boolean(obj.last_ok), obj.last_msg || "");
                _pumpQueue();
            }
        });
        _readJson(cfg.usbUrl, function(obj) { usbData = obj; });
    }

    function _reloadDomainFiles() {
        if (!cfg) return;
        _readJson(cfg.settingsUrl,    function(obj) { settingsData = obj; dataUpdated(); });
        _readJson(cfg.dashboardUrl,   function(obj) { dashboardData = obj; dataUpdated(); });
        _readJson(cfg.fuelUrl,        function(obj) { fuelData = obj; dataUpdated(); });
        _readJson(cfg.tripsUrl,       function(obj) { tripsData = obj; dataUpdated(); });
        _readJson(cfg.maintenanceUrl, function(obj) { maintData = obj; dataUpdated(); });
        _readJson(cfg.usbUrl,         function(obj) { usbData = obj; dataUpdated(); });
    }

    function initialLoad() {
        refreshAll();
        _reloadDomainFiles();
    }

    function _readJson(url, cb) {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", url + "?_t=" + new Date().getTime(), true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if ((xhr.status === 200 || xhr.status === 0) && xhr.responseText) {
                    try {
                        var parsed = JSON.parse(xhr.responseText);
                        if (parsed) cb(parsed);
                    } catch (e) {}
                }
            }
        };
        xhr.send();
    }

    Timer {
        id: pollTimer
        interval: 1500
        running: cfg !== null
        repeat: true
        onTriggered: {
            if (dataMgr._inFlightReqId !== "") {
                dataMgr._inFlightTicks += 1;
                if (dataMgr._inFlightTicks > 25) {
                    dataMgr._inFlightReqId = "";
                    pollTimer.interval = 1500;
                    dataMgr._pumpQueue();
                }
            }
            dataMgr.refreshAll();
        }
    }
}
