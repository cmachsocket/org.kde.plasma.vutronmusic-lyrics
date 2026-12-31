import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents

PlasmoidItem {
    readonly property string config_fixed_width: Plasmoid.configuration.fixed_width
    readonly property int config_max_width: Plasmoid.configuration.max_width
    readonly property string config_text_color: Plasmoid.configuration.text_color
    readonly property string config_text_font: Plasmoid.configuration.text_font
    readonly property int config_time_offset: Plasmoid.configuration.time_offset
    readonly property string config_translation: Plasmoid.configuration.translation
    readonly property int config_update_time: Math.max(10, Plasmoid.configuration.update_time || 100)
    readonly property int config_vertical_offset: Plasmoid.configuration.vertical_offset
    readonly property int config_port: Plasmoid.configuration.port

    // Slow polling when VutronMusic is not running so a closed player
    // does not cause a request and a log line every update_time ms.
    readonly property int retry_interval: 2000
    readonly property int request_timeout: 1500

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: ColumnLayout {
        id: fullRep

        property string lyric_first: ""
        property string lyric_secondary: ""
        property int seek: 0
        property bool trans: true
        property int update_time: 100
        property bool player_available: true
        property bool requesting: false
        property var current_xhr: null

        function update() {
            if (requesting) {
                return;
            }
            requesting = true;

            let xhr = new XMLHttpRequest();
            current_xhr = xhr;
            watchdog.restart();

            xhr.open("GET", "http://127.0.0.1:" + config_port + "/local-asset/player");
            xhr.onreadystatechange = function () {
                if (xhr.readyState !== 4 || current_xhr !== xhr) {
                    return;
                }
                watchdog.stop();
                current_xhr = null;
                requesting = false;
                if (xhr.status === 200) {
                    if (!player_available) {
                        console.log("vutronmusic-lyrics: player is reachable again");
                        player_available = true;
                    }
                    showLyrics(xhr.responseText);
                } else {
                    if (player_available) {
                        console.log("vutronmusic-lyrics: player is not reachable (HTTP status " + xhr.status + "), polling every " + retry_interval + " ms");
                        player_available = false;
                    }
                    lyric_first = lyric_secondary = "";
                }
            };
            xhr.send();
        }
        function showLyrics(text) {
            let res = null;
            try {
                res = JSON.parse(text);
            } catch (e) {
                lyric_first = lyric_secondary = "";
                return;
            }
            let data = res && res.data;
            let lyric = data && data.lyric;
            if (!lyric || typeof lyric.lrc !== "string") {
                lyric_first = lyric_secondary = "";
                return;
            }
            let threshold = data.progress + config_time_offset * 0.001;
            let first = lastLyric(lyric.lrc, threshold);
            if (first === "") {
                lyric_first = lyric_secondary = "";
                return;
            }
            lyric_first = first;
            lyric_secondary = "";
            if (config_translation === "translation") {
                lyric_secondary = lastLyric(lyric.tlyric, threshold);
            } else if (config_translation === "romaji") {
                lyric_secondary = lastLyric(lyric.romalrc, threshold);
            }
        }
        // Return the content of the last LRC line whose timestamp is not
        // after threshold. Non-timestamp lines (metadata, empty lines) are
        // ignored instead of raising TypeError.
        function lastLyric(text, threshold) {
            if (typeof text !== "string" || text === "") {
                return "";
            }
            // 直接按行匹配 [分钟:秒]歌词 格式，不再用 split 生成数组；
            // 同时兼容 [mm:ss.xx] 和 [mm:ss:xx] 两种时间戳写法。
            let re = /^\[(\d+):(\d+)(?:[.:](\d+))?\]([^\r\n]*)/gm;
            let result = "";
            let m;
            while ((m = re.exec(text)) !== null) {
                let minute = parseInt(m[1], 10);
                let second = parseInt(m[2], 10);
                let fraction = m[3] ? parseInt(m[3], 10) / Math.pow(10, m[3].length) : 0;
                if (minute * 60 + second + fraction > threshold) {
                    break;
                }
                result = m[4];
            }
            return result;
        }
        anchors.fill: parent
        anchors.topMargin: config_vertical_offset
        spacing: 0

        //Layout.
        Label {
            id: lyric_label_first

            Layout.maximumWidth: {
                if (config_max_width > 0) {
                    if (config_fixed_width !== "disable") {
                        return config_max_width;
                    }
                    return Math.min(config_max_width, Math.max(lyric_label_first.implicitWidth, lyric_label_secondary.implicitWidth));
                } else {
                    return -1;
                }
            }
            Layout.minimumWidth: (config_max_width > 0 && config_fixed_width !== "disable") ? config_max_width : -1
            color: config_text_color
            elide: Text.ElideRight
            font: config_text_font || PlasmaCore.Theme.textColor
            horizontalAlignment: Text.AlignHCenter
            text: fullRep.lyric_first
            verticalAlignment: Text.AlignVCenter
        }
        Label {
            id: lyric_label_secondary
            visible: config_translation !== "disable" && fullRep.lyric_secondary !== ""
            Layout.maximumWidth: {
                if (config_max_width > 0) {
                    if (config_fixed_width !== "disable") {
                        return config_max_width;
                    }
                    return Math.min(config_max_width, Math.max(lyric_label_first.implicitWidth, lyric_label_secondary.implicitWidth));
                } else {
                    return -1;
                }
            }
            Layout.minimumWidth: (config_max_width > 0 && config_fixed_width !== "disable") ? config_max_width : -1
            color: config_text_color
            elide: Text.ElideRight
            font: config_text_font || PlasmaCore.Theme.textColor
            horizontalAlignment: Text.AlignHCenter
            text: fullRep.lyric_secondary
            verticalAlignment: Text.AlignVCenter
        }
        Timer {
            id: poll_timer
            interval: fullRep.player_available ? config_update_time : retry_interval
            repeat: true
            running: true
            triggeredOnStart: true

            onTriggered: {
                fullRep.update();
            }
        }
        Timer {
            id: watchdog
            interval: request_timeout
            repeat: false
            onTriggered: {
                if (!fullRep.current_xhr) {
                    return;
                }
                let xhr = fullRep.current_xhr;
                fullRep.current_xhr = null;
                fullRep.requesting = false;
                try {
                    xhr.abort();
                } catch (e) {
                }
                if (fullRep.player_available) {
                    console.log("vutronmusic-lyrics: player request timed out, polling every " + retry_interval + " ms");
                    fullRep.player_available = false;
                }
                fullRep.lyric_first = fullRep.lyric_secondary = "";
            }
        }
    }
}
