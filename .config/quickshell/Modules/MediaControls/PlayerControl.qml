pragma ComponentBehavior: Bound

import qs.Modules.Common
import qs.Modules.Common.Widgets
import qs.Services
import qs.Modules.Common.Functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets

Item { // Player instance
    id: playerController
    required property MprisPlayer player
    readonly property real contentPadding: 13
    readonly property real popupRounding: Appearance.rounding.screenRounding - Appearance.sizes.elevationMargin + 1
    readonly property real artRounding: Appearance.rounding.verysmall
    property real trackLength: 0
    property real trackPosition: 0
    property bool playing: false
    property string trackTitle: ""
    property string trackArtist: ""
    property string artUrl: ""
    property string artFilePath: MprisController.coverArtFilePath(artUrl)
    property string displayedArtFilePath: ""
    property color artDominantColor: displayedArtFilePath.length > 0
        ? (colorQuantizer?.colors[0] || Appearance.m3colors.m3secondaryContainer)
        : Appearance.m3colors.m3secondaryContainer
    property list<real> visualizerPoints: []
    property real maxVisualizerValue: 1000 // Max value in the data points
    property int visualizerSmoothing: 2 // Number of points to average for smoothing
    readonly property bool hasLiveTrack: player !== null && MprisController.hasTrackData(player)

    // Ignore teardown-only browser artwork and freeze the final real track frame.
    Binding on trackLength {
        when: playerController.hasLiveTrack
        value: MprisController.trackLengthFor(playerController.player)
        restoreMode: Binding.RestoreNone
    }
    Binding on trackPosition {
        when: playerController.hasLiveTrack
        value: playerController.player?.position ?? 0
        restoreMode: Binding.RestoreNone
    }
    Binding on playing {
        when: playerController.hasLiveTrack
        value: playerController.player?.isPlaying ?? false
        restoreMode: Binding.RestoreNone
    }
    Binding on trackTitle {
        when: playerController.hasLiveTrack
        value: playerController.player?.trackTitle ?? ""
        restoreMode: Binding.RestoreNone
    }
    Binding on trackArtist {
        when: playerController.hasLiveTrack
        value: playerController.player?.trackArtist ?? ""
        restoreMode: Binding.RestoreNone
    }
    Binding on artUrl {
        when: playerController.hasLiveTrack
        value: MprisController.coverArtUrlFor(playerController.player)
        restoreMode: Binding.RestoreNone
    }

    implicitWidth: Appearance.sizes.mediaControlsWidth
    implicitHeight: Appearance.sizes.mediaControlsHeight

    component TrackChangeButton: RippleButton {
        id: trackChangeButton
        implicitWidth: 24
        implicitHeight: 24

        property var iconName
        colBackground: ColorUtils.transparentize(playerController.blendedColors.colSecondaryContainer, 1)
        colBackgroundHover: playerController.blendedColors.colSecondaryContainerHover
        colRipple: playerController.blendedColors.colSecondaryContainerActive

        contentItem: MaterialSymbol {
            iconSize: Appearance.font.pixelSize.huge
            fill: 1
            horizontalAlignment: Text.AlignHCenter
            color: playerController.blendedColors.colOnSecondaryContainer
            text: trackChangeButton.iconName

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }
    }

    // Quickshell extrapolates position locally; keep short clips moving smoothly.
    Timer {
        running: playerController.hasLiveTrack && playerController.playing
        interval: 16
        repeat: true
        onTriggered: {
            playerController.player?.positionChanged()
        }
    }

    function refreshDisplayedArt(): void {
        // clear stale art until the new cover is ready
        displayedArtFilePath = MprisController.isCoverArtReady(artUrl)
            ? Qt.resolvedUrl(artFilePath)
            : ""
    }

    onArtFilePathChanged: refreshDisplayedArt()

    Connections {
        target: MprisController
        function onCoverArtReady(readyArtUrl: string): void {
            if (readyArtUrl === playerController.artUrl)
                playerController.refreshDisplayedArt()
        }
    }

    Component.onCompleted: refreshDisplayedArt()

    ColorQuantizer {
        id: colorQuantizer
        source: playerController.displayedArtFilePath
        depth: 0 // 2^0 = 1 color
        rescaleSize: 1 // Rescale to 1x1 pixel for faster processing
    }

    property bool backgroundIsDark: artDominantColor.hslLightness < 0.5
    property QtObject blendedColors: QtObject {
        property color colLayer0: ColorUtils.mix(Appearance.colors.colLayer0, playerController.artDominantColor, (playerController.backgroundIsDark && Appearance.m3colors.darkmode) ? 0.6 : 0.5)
        property color colLayer1: ColorUtils.mix(Appearance.colors.colLayer1, playerController.artDominantColor, 0.5)
        property color colOnLayer0: ColorUtils.mix(Appearance.colors.colOnLayer0, playerController.artDominantColor, 0.5)
        property color colOnLayer1: ColorUtils.mix(Appearance.colors.colOnLayer1, playerController.artDominantColor, 0.5)
        property color colSubtext: ColorUtils.mix(Appearance.colors.colOnLayer1, playerController.artDominantColor, 0.5)
        property color colPrimary: ColorUtils.mix(ColorUtils.adaptToAccent(Appearance.colors.colPrimary, playerController.artDominantColor), playerController.artDominantColor, 0.5)
        property color colPrimaryHover: ColorUtils.mix(ColorUtils.adaptToAccent(Appearance.colors.colPrimaryHover, playerController.artDominantColor), playerController.artDominantColor, 0.3)
        property color colPrimaryActive: ColorUtils.mix(ColorUtils.adaptToAccent(Appearance.colors.colPrimaryActive, playerController.artDominantColor), playerController.artDominantColor, 0.3)
        property color colSecondaryContainer: ColorUtils.mix(Appearance.m3colors.m3secondaryContainer, playerController.artDominantColor, 0.15)
        property color colSecondaryContainerHover: ColorUtils.mix(Appearance.colors.colSecondaryContainerHover, playerController.artDominantColor, 0.3)
        property color colSecondaryContainerActive: ColorUtils.mix(Appearance.colors.colSecondaryContainerActive, playerController.artDominantColor, 0.5)
        property color colOnPrimary: ColorUtils.mix(ColorUtils.adaptToAccent(Appearance.m3colors.m3onPrimary, playerController.artDominantColor), playerController.artDominantColor, 0.5)
        property color colOnSecondaryContainer: ColorUtils.mix(Appearance.m3colors.m3onSecondaryContainer, playerController.artDominantColor, 0.5)

    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle { // Background
        id: background
        anchors.fill: parent
        anchors.margins: Appearance.sizes.elevationMargin
        color: playerController.blendedColors.colLayer0
        radius: playerController.popupRounding

        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: background.width
                height: background.height
                radius: background.radius
            }
        }

        Image {
            id: blurredArt
            anchors.fill: parent
            source: playerController.displayedArtFilePath
            sourceSize.width: background.width
            sourceSize.height: background.height
            fillMode: Image.PreserveAspectCrop
            cache: false
            antialiasing: true
            asynchronous: true

            layer.enabled: true
            layer.effect: MultiEffect {
                source: blurredArt
                saturation: 0.2
                blurEnabled: true
                blurMax: 100
                blur: 1
            }

            Rectangle {
                anchors.fill: parent
                color: ColorUtils.transparentize(playerController.blendedColors.colLayer0, 0.25)
                radius: playerController.popupRounding
            }
        }

        WaveVisualizer {
            id: visualizerCanvas
            anchors.fill: parent
            live: playerController.playing
            points: playerController.visualizerPoints
            maxVisualizerValue: playerController.maxVisualizerValue
            smoothing: playerController.visualizerSmoothing
            color: playerController.blendedColors.colPrimary
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: playerController.contentPadding
            spacing: 15

            Rectangle { // Art background
                id: artBackground
                Layout.fillHeight: true
                implicitWidth: height
                radius: playerController.artRounding
                color: ColorUtils.transparentize(playerController.blendedColors.colLayer1, 0.5)

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: artBackground.width
                        height: artBackground.height
                        radius: artBackground.radius
                    }
                }

                Image { // Art image
                    id: mediaArt
                    property int size: parent.height
                    anchors.fill: parent

                    source: playerController.displayedArtFilePath
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    antialiasing: true
                    asynchronous: true

                    onStatusChanged: {
                        if (status === Image.Error)
                            playerController.displayedArtFilePath = "" // drop unreadable cover
                    }

                    width: size
                    height: size
                    sourceSize.width: size
                    sourceSize.height: size
                }
            }

            ColumnLayout { // Info & controls
                Layout.fillHeight: true
                spacing: 2

                StyledText {
                    id: trackTitle
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.large
                    color: playerController.blendedColors.colOnLayer0
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    elide: Text.ElideRight
                    text: StringUtils.cleanMusicTitle(playerController.trackTitle) || "Untitled"
                }
                StyledText {
                    id: trackArtist
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: playerController.blendedColors.colSubtext
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    elide: Text.ElideRight
                    text: playerController.trackArtist
                }
                Item { Layout.fillHeight: true }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: trackTime.implicitHeight + sliderRow.implicitHeight

                    StyledText {
                        id: trackTime
                        anchors.bottom: sliderRow.top
                        anchors.bottomMargin: 5
                        anchors.left: parent.left
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: playerController.blendedColors.colSubtext
                        elide: Text.ElideRight
                        text: `${StringUtils.friendlyTimeForSeconds(playerController.trackPosition)} / ${StringUtils.friendlyTimeForSeconds(playerController.trackLength)}`
                    }
                    RowLayout {
                        id: sliderRow
                        anchors {
                            bottom: parent.bottom
                            left: parent.left
                            right: parent.right
                        }
                        TrackChangeButton {
                            iconName: "skip_previous"
                            onClicked: MprisController.previous(playerController.player)
                        }
                        Item {
                            id: progressBarContainer
                            Layout.fillWidth: true
                            implicitHeight: progressBar.implicitHeight

                            StyledProgressBar {
                                id: progressBar
                                anchors.fill: parent
                                highlightColor: playerController.blendedColors.colPrimary
                                trackColor: playerController.blendedColors.colSecondaryContainer
                                value: playerController.trackLength > 0
                                    ? playerController.trackPosition / playerController.trackLength
                                    : 0
                                wavy: playerController.playing
                                showStopPoint: false
                            }
                        }
                        TrackChangeButton {
                            iconName: "skip_next"
                            onClicked: playerController.player?.next()
                        }
                    }

                    RippleButton {
                        id: playPauseButton
                        anchors.right: parent.right
                        anchors.bottom: sliderRow.top
                        anchors.bottomMargin: 5
                        property real size: 44
                        implicitWidth: size
                        implicitHeight: size
                        onClicked: playerController.player?.togglePlaying()

                        buttonRadius: playerController.playing ? Appearance?.rounding.normal : size / 2
                        colBackground: playerController.playing ? playerController.blendedColors.colPrimary : playerController.blendedColors.colSecondaryContainer
                        colBackgroundHover: playerController.playing ? playerController.blendedColors.colPrimaryHover : playerController.blendedColors.colSecondaryContainerHover
                        colRipple: playerController.playing ? playerController.blendedColors.colPrimaryActive : playerController.blendedColors.colSecondaryContainerActive

                        contentItem: MaterialSymbol {
                            iconSize: Appearance.font.pixelSize.huge
                            fill: 1
                            horizontalAlignment: Text.AlignHCenter
                            color: playerController.playing ? playerController.blendedColors.colOnPrimary : playerController.blendedColors.colOnSecondaryContainer
                            text: playerController.playing ? "pause" : "play_arrow"

                            Behavior on color {
                                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                            }
                        }
                    }
                }
            }
        }
    }
}
