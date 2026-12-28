import QtQuick
import QtQuick.Controls
import Quickshell
import "../../theme"
import "../../i18n"
import "../../services"
import "../ui"

// Lazy 920x600 Ceramic Bento File Manager FloatingWindow (0% idle CPU/RAM when closed)
Item {
    id: filesRoot

    readonly property bool isOpen: FilesService.open
    property bool closing: false

    Loader {
        id: filesLoader
        readonly property bool isOpen: filesRoot.isOpen
        active: filesRoot.isOpen || filesRoot.closing
        sourceComponent: filesWindowComponent

        onIsOpenChanged: {
            if (isOpen) {
                filesRoot.closing = false;
                if (item && item.playEnter) {
                    item.playEnter();
                }
            } else if (item && item.playExit) {
                filesRoot.closing = true;
                item.playExit();
            }
        }
    }

    Component {
        id: filesWindowComponent

        FloatingWindow {
            id: win

            readonly property real dpr: (Screen.devicePixelRatio && Screen.devicePixelRatio > 0)
                ? Screen.devicePixelRatio
                : 1.0

            property real animOpacity: 0.0
            property real animScale: 0.97

            // Toolbar path edit state
            property bool editingPath: false
            property string pathDraft: ""

            // Inline context menu state
            property bool ctxOpen: false
            property real ctxX: 0
            property real ctxY: 0
            property var ctxItem: null
            property bool sortMenuOpen: false
            property real sortMenuX: 0
            property real sortMenuY: 0
            readonly property real sortMenuWidth: 196

            // Inline modal dialog state ("", "mkdir", "rename", "extractTo", "emptyTrash")
            property string modalKind: ""
            property string modalInput: ""
            property string modalTargetPath: ""
            property string modalPassword: ""

            readonly property bool hasInlineOverlay: ctxOpen || sortMenuOpen
                || modalKind.length > 0
                || FilesService.pendingExecPath.length > 0
                || FilesService.pendingPasswordArchive.length > 0

            readonly property bool modalNameInvalid: {
                if (modalKind !== "mkdir" && modalKind !== "rename") return false;
                const s = modalInput;
                return s.length === 0 || s === "." || s === ".." || s.indexOf("/") !== -1 || s.indexOf("\\") !== -1;
            }

            readonly property var breadcrumbs: {
                const p = FilesService.currentPath || "/";
                if (FilesService.isTrash) {
                    return [{ label: Strings.filesTrash, path: p }];
                }
                if (p === "/") return [{ label: "/", path: "/" }];
                const parts = p.split("/").filter(function(seg) { return seg.length > 0; });
                const out = [{ label: "/", path: "/" }];
                let acc = "";
                for (let i = 0; i < parts.length; ++i) {
                    acc += "/" + parts[i];
                    out.push({ label: parts[i], path: acc });
                }
                return out;
            }

            title: Strings.filesTitle
            implicitWidth: 920
            implicitHeight: 600
            minimumSize: Qt.size(720, 460)
            color: "transparent"
            visible: true

            onVisibleChanged: {
                if (!visible && FilesService.open) {
                    FilesService.closeWindow();
                }
            }

            function playEnter() {
                exitAnim.stop();
                if (!Theme.motionEnabled) {
                    animOpacity = 1.0;
                    animScale = 1.0;
                } else {
                    animOpacity = 0.0;
                    animScale = 0.97;
                    enterAnim.restart();
                }
                keyHandler.forceActiveFocus();
            }

            function playExit() {
                enterAnim.stop();
                if (!Theme.motionEnabled) {
                    filesRoot.closing = false;
                } else {
                    exitAnim.restart();
                }
            }

            Component.onCompleted: {
                if (FilesService.open) {
                    playEnter();
                }
            }

            function openContextMenu(itemData, sceneX, sceneY) {
                ctxItem = itemData;
                if (itemData && itemData.path && !FilesService.isSelected(itemData.path)) {
                    FilesService.selectSingle(itemData.path);
                }
                const menuW = 196;
                const menuH = itemData && itemData.isArchive ? 292 : 244;
                ctxX = Math.max(8, Math.min(shellCard.width - menuW - 8, sceneX));
                ctxY = Math.max(8, Math.min(shellCard.height - menuH - 8, sceneY));
                ctxOpen = true;
            }

            function closeContextMenu() {
                ctxOpen = false;
                ctxItem = null;
            }

            function openSortMenu(anchorItem) {
                closeContextMenu();
                // Map into the menu's own parent: the window chrome places its children below the titlebar
                const host = sortMenu.parent;
                const pt = anchorItem.mapToItem(host, 0, anchorItem.height + 4);
                sortMenuX = Math.max(8, Math.min(host.width - sortMenuWidth - 8, pt.x + anchorItem.width - sortMenuWidth));
                sortMenuY = pt.y;
                sortMenuOpen = true;
            }

            function openMkdirDialog() {
                closeContextMenu();
                modalKind = "mkdir";
                modalInput = "";
                modalTargetPath = FilesService.currentPath;
                Qt.callLater(function() { modalField.forceActiveFocus(); });
            }

            function openRenameDialog(itemData) {
                if (!itemData || !itemData.path) return;
                closeContextMenu();
                modalKind = "rename";
                modalInput = itemData.name || "";
                modalTargetPath = itemData.path;
                Qt.callLater(function() {
                    modalField.forceActiveFocus();
                    modalField.selectAll();
                });
            }

            function openExtractToDialog(archivePath) {
                if (!archivePath) return;
                closeContextMenu();
                modalKind = "extractTo";
                modalInput = FilesService.currentPath;
                modalTargetPath = archivePath;
                Qt.callLater(function() {
                    modalField.forceActiveFocus();
                    modalField.selectAll();
                });
            }

            function submitModal() {
                if (modalKind === "mkdir") {
                    if (modalNameInvalid) return;
                    FilesService.createFolder(modalInput);
                } else if (modalKind === "rename") {
                    if (modalNameInvalid) return;
                    FilesService.renamePath(modalTargetPath, modalInput);
                } else if (modalKind === "extractTo") {
                    if (modalInput.trim().length === 0) return;
                    FilesService.extractArchive(modalTargetPath, modalInput.trim(), "");
                } else if (modalKind === "emptyTrash") {
                    FilesService.emptyTrash();
                } else if (modalKind === "deletePerm") {
                    FilesService.deletePermanentPaths(FilesService.selectedPaths.slice());
                }
                modalKind = "";
                modalInput = "";
                modalTargetPath = "";
                keyHandler.forceActiveFocus();
            }

            function cancelOverlays() {
                if (sortMenuOpen) {
                    sortMenuOpen = false;
                    return true;
                }
                if (ctxOpen) {
                    closeContextMenu();
                    return true;
                }
                if (modalKind.length > 0) {
                    modalKind = "";
                    modalInput = "";
                    keyHandler.forceActiveFocus();
                    return true;
                }
                if (FilesService.pendingExecPath.length > 0) {
                    FilesService.pendingExecPath = "";
                    FilesService.pendingExecName = "";
                    keyHandler.forceActiveFocus();
                    return true;
                }
                if (FilesService.pendingPasswordArchive.length > 0) {
                    FilesService.pendingPasswordArchive = "";
                    FilesService.pendingPasswordDest = "";
                    modalPassword = "";
                    keyHandler.forceActiveFocus();
                    return true;
                }
                if (editingPath) {
                    editingPath = false;
                    keyHandler.forceActiveFocus();
                    return true;
                }
                if (filterInput.activeFocus || filterInput.text.length > 0) {
                    filterInput.text = "";
                    keyHandler.forceActiveFocus();
                    return true;
                }
                if (marqueeMouse.dragging) {
                    marqueeMouse.dragging = false;
                    return true;
                }
                if (FilesService.selectedPaths.length > 0) {
                    FilesService.selectedPaths = [];
                    FilesService.focusIndex = -1;
                    FilesService.anchorIndex = -1;
                    keyHandler.forceActiveFocus();
                    return true;
                }
                return false;
            }

            ParallelAnimation {
                id: enterAnim
                NumberAnimation { target: win; property: "animOpacity"; to: 1.0; duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
                NumberAnimation { target: win; property: "animScale"; to: 1.0; duration: Theme.animPopoverIn; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: exitAnim
                NumberAnimation { target: win; property: "animOpacity"; to: 0.0; duration: Theme.animPopoverOut; easing.type: Easing.InCubic }
                NumberAnimation { target: win; property: "animScale"; to: 0.97; duration: Theme.animPopoverOut; easing.type: Easing.InCubic }
                onFinished: {
                    if (!FilesService.open) {
                        filesRoot.closing = false;
                    }
                }
            }

            FocusScope {
                id: keyHandler
                anchors.fill: parent
                focus: true

                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        win.cancelOverlays();
                        event.accepted = true;
                        return;
                    }
                    if (win.hasInlineOverlay) {
                        if ((win.modalKind === "deletePerm" || win.modalKind === "emptyTrash")
                            && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                            win.submitModal();
                            event.accepted = true;
                        }
                        return;
                    }
                    const ctrl = Boolean(event.modifiers & Qt.ControlModifier);
                    const alt = Boolean(event.modifiers & Qt.AltModifier);
                    const shift = Boolean(event.modifiers & Qt.ShiftModifier);
                    const typing = filterInput.activeFocus || pathInput.activeFocus;

                    function stepSelection(delta) {
                        const idx = FilesService.moveSelection(delta, shift);
                        if (idx >= 0) {
                            if (FilesService.viewMode === "grid") {
                                fileGridView.positionViewAtIndex(idx, GridView.Contain);
                            } else {
                                fileListView.positionViewAtIndex(idx, ListView.Contain);
                            }
                        }
                    }

                    if (ctrl && event.key === Qt.Key_L) {
                        win.pathDraft = FilesService.currentPath;
                        win.editingPath = true;
                        Qt.callLater(function() {
                            pathInput.forceActiveFocus();
                            pathInput.selectAll();
                        });
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_F) {
                        filterInput.forceActiveFocus();
                        filterInput.selectAll();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_H) {
                        FilesService.toggleHidden();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_C && !typing) {
                        FilesService.copySelected();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_X && !typing) {
                        FilesService.cutSelected();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_V && !typing) {
                        FilesService.paste();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_A && !typing) {
                        FilesService.selectAll();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_F2 && FilesService.selectedPaths.length === 1) {
                        const p = FilesService.selectedPaths[0];
                        const list = FilesService.filteredItems;
                        for (let i = 0; i < list.length; ++i) {
                            if (list[i] && list[i].path === p) {
                                win.openRenameDialog(list[i]);
                                break;
                            }
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete && FilesService.selectedPaths.length > 0 && !typing) {
                        if (shift) {
                            win.closeContextMenu();
                            win.modalKind = "deletePerm";
                        } else if (!FilesService.isTrash) {
                            FilesService.trashPaths(FilesService.selectedPaths);
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backspace && !typing) {
                        FilesService.goUp();
                        event.accepted = true;
                    } else if (alt && event.key === Qt.Key_Left) {
                        FilesService.goBack();
                        event.accepted = true;
                    } else if (alt && event.key === Qt.Key_Right) {
                        FilesService.goForward();
                        event.accepted = true;
                    } else if (!ctrl && !alt && !typing && event.key === Qt.Key_Down) {
                        const step = FilesService.viewMode === "grid"
                            ? Math.max(1, Math.floor(fileGridView.width / fileGridView.cellWidth))
                            : 1;
                        stepSelection(step);
                        event.accepted = true;
                    } else if (!ctrl && !alt && !typing && event.key === Qt.Key_Up) {
                        const step = FilesService.viewMode === "grid"
                            ? Math.max(1, Math.floor(fileGridView.width / fileGridView.cellWidth))
                            : 1;
                        stepSelection(-step);
                        event.accepted = true;
                    } else if (!ctrl && !alt && !typing && event.key === Qt.Key_Right) {
                        stepSelection(1);
                        event.accepted = true;
                    } else if (!ctrl && !alt && !typing && event.key === Qt.Key_Left) {
                        stepSelection(-1);
                        event.accepted = true;
                    } else if (!ctrl && !alt && !typing && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                        const idx = FilesService.focusIndex;
                        if (idx >= 0 && idx < FilesService.filteredItems.length) {
                            const item = FilesService.filteredItems[idx];
                            if (item.isArchive) {
                                FilesService.extractArchive(item.path, FilesService.currentPath, "");
                            } else {
                                FilesService.openItem(item);
                            }
                            event.accepted = true;
                        }
                    } else if (ctrl && (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal)) {
                        FilesService.zoomIn();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_Minus) {
                        FilesService.zoomOut();
                        event.accepted = true;
                    } else if (ctrl && event.key === Qt.Key_0) {
                        FilesService.resetZoom();
                        event.accepted = true;
                    }
                }

                // Outer Ceramic Bento Window Chrome (bezel + full-width title pill with | — □ ×)
                CeramicWindowChrome {
                    id: shellCard
                    anchors.fill: parent
                    targetWindow: win
                    iconName: "folder"
                    title: Strings.filesTitle
                    opacity: win.animOpacity
                    scale: win.animScale
                    transformOrigin: Item.Center
                    onMinimizeRequested: Quickshell.execDetached(["umbriel", "msg", "window-minimize"])
                    onMaximizeRequested: Quickshell.execDetached(["umbriel", "msg", "window-toggle-maximize"])
                    onCloseRequested: FilesService.closeWindow()

                    // Direct Ceramic Bento two-pane body on windowBezelBg (zero corner clipping or duplicate borders)
                    Row {
                        anchors.fill: parent
                        spacing: Theme.bentoSpacing

                        // ====================================================
                        // LEFT SIDEBAR (196px): Places, Devices, Feedback Pill
                        // ====================================================
                        Item {
                            id: sidebarCard
                            width: 196
                            height: parent.height

                            // Places & Devices scrollable list
                            Flickable {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: feedbackSlot.top
                                anchors.leftMargin: 3
                                anchors.rightMargin: 3
                                anchors.topMargin: 2
                                anchors.bottomMargin: 6
                                contentWidth: width
                                contentHeight: sideCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                Column {
                                    id: sideCol
                                    width: parent.width
                                    spacing: 2

                                    UiText {
                                        leftPadding: 8
                                        bottomPadding: 4
                                        role: "micro"
                                        font.weight: Font.DemiBold
                                        text: Strings.filesPlaces
                                        color: Theme.textMuted
                                    }

                                    Repeater {
                                        model: FilesService.places

                                        delegate: Rectangle {
                                            id: placeRow
                                            required property var modelData
                                            readonly property bool active: modelData && FilesService.currentPath === modelData.path

                                            width: sideCol.width
                                            height: 30
                                            radius: Theme.bentoRowRadius
                                            color: active ? Theme.surfaceActive : "transparent"
                                            border.width: active ? Theme.borderWidth : 0
                                            border.color: Theme.borderActive

                                            // Surgical 3px Coral active indicator bar
                                            Rectangle {
                                                visible: placeRow.active
                                                anchors.left: parent.left
                                                anchors.leftMargin: 2
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 3
                                                height: 16
                                                radius: 1.5
                                                color: Theme.accent
                                            }

                                            StateOverlay {
                                                hovered: placeMouse.containsMouse
                                                pressed: placeMouse.pressed
                                                activeSurface: placeRow.active
                                            }

                                            Row {
                                                anchors.left: parent.left
                                                anchors.leftMargin: 9
                                                anchors.right: parent.right
                                                anchors.rightMargin: 8
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 8
                                                transform: Translate {
                                                    x: (!placeRow.active && placeMouse.containsMouse && Theme.motionEnabled) ? 2 : 0
                                                    Behavior on x {
                                                        NumberAnimation {
                                                            duration: Theme.motionEnabled ? Math.round(110 * Theme.motionScale) : 0
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }

                                                Icon {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    name: placeRow.modelData ? placeRow.modelData.icon : "folder"
                                                    size: 14
                                                    color: placeRow.active ? Theme.accent : (placeMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary)
                                                }

                                                UiText {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 22
                                                    role: "body"
                                                    font.weight: placeRow.active ? Font.DemiBold : Font.Medium
                                                    text: placeRow.modelData ? placeRow.modelData.label : ""
                                                    color: Theme.textPrimary
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: placeMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    win.closeContextMenu();
                                                    if (placeRow.modelData && placeRow.modelData.path) {
                                                        FilesService.navigate(placeRow.modelData.path, true);
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Conditional Devices section
                                    Rectangle {
                                        visible: FilesService.devices.length > 0
                                        width: parent.width
                                        height: 1
                                        color: Theme.borderHairline
                                    }

                                    UiText {
                                        visible: FilesService.devices.length > 0
                                        leftPadding: 8
                                        topPadding: 6
                                        bottomPadding: 4
                                        role: "micro"
                                        font.weight: Font.DemiBold
                                        text: Strings.filesDevices
                                        color: Theme.textMuted
                                    }

                                    Repeater {
                                        model: FilesService.devices

                                        delegate: Rectangle {
                                            id: devRow
                                            required property var modelData
                                            readonly property bool mounted: Boolean(modelData && modelData.mounted)
                                            readonly property bool active: Boolean(modelData && modelData.path && FilesService.currentPath === modelData.path)
                                            readonly property bool isBusy: Boolean(modelData && FilesService.busyDevice === modelData.devPath)
                                            readonly property bool canEject: Boolean(modelData && (modelData.mounted || modelData.removable))

                                            width: sideCol.width
                                            height: 30
                                            radius: Theme.bentoRowRadius
                                            color: active ? Theme.surfaceActive : "transparent"
                                            border.width: active ? Theme.borderWidth : 0
                                            border.color: Theme.borderActive
                                            opacity: isBusy ? 0.55 : (mounted ? 1.0 : 0.78)

                                            // Surgical 3px Coral active indicator bar
                                            Rectangle {
                                                visible: devRow.active
                                                anchors.left: parent.left
                                                anchors.leftMargin: 2
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 3
                                                height: 16
                                                radius: 1.5
                                                color: Theme.accent
                                            }

                                            StateOverlay {
                                                hovered: devMouse.containsMouse
                                                pressed: devMouse.pressed
                                                activeSurface: devRow.active
                                            }

                                            Row {
                                                anchors.left: parent.left
                                                anchors.leftMargin: 9
                                                anchors.right: ejectBtn.visible ? ejectBtn.left : parent.right
                                                anchors.rightMargin: ejectBtn.visible ? 4 : 8
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 8
                                                transform: Translate {
                                                    x: (!devRow.active && devMouse.containsMouse && Theme.motionEnabled) ? 2 : 0
                                                    Behavior on x {
                                                        NumberAnimation {
                                                            duration: Theme.motionEnabled ? Math.round(110 * Theme.motionScale) : 0
                                                            easing.type: Easing.OutCubic
                                                        }
                                                    }
                                                }

                                                Icon {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    name: (devRow.modelData && devRow.modelData.icon) ? devRow.modelData.icon : "hard-drive"
                                                    size: 14
                                                    color: devRow.active ? Theme.accent : (devMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary)
                                                }

                                                UiText {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: Math.max(20, parent.width - 22)
                                                    role: "body"
                                                    font.weight: devRow.active ? Font.DemiBold : Font.Medium
                                                    text: devRow.modelData ? devRow.modelData.label : ""
                                                    color: Theme.textPrimary
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            // Safe Unmount / Eject button
                                            Rectangle {
                                                id: ejectBtn
                                                visible: devRow.canEject
                                                anchors.right: parent.right
                                                anchors.rightMargin: 4
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 22
                                                height: 22
                                                radius: 5
                                                z: 2
                                                color: ejectMouse.containsMouse ? Theme.dangerSubtle : "transparent"

                                                Icon {
                                                    anchors.centerIn: parent
                                                    name: "eject"
                                                    size: 12
                                                    color: ejectMouse.containsMouse ? Theme.danger : Theme.textMuted
                                                }

                                                MouseArea {
                                                    id: ejectMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: !devRow.isBusy
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: {
                                                        win.closeContextMenu();
                                                        FilesService.ejectDevice(devRow.modelData);
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: devMouse
                                                anchors.fill: parent
                                                anchors.rightMargin: ejectBtn.visible ? 28 : 0
                                                hoverEnabled: true
                                                enabled: !devRow.isBusy
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    win.closeContextMenu();
                                                    FilesService.openDevice(devRow.modelData);
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Ephemeral feedback pill slot at sidebar footer
                            Item {
                                id: feedbackSlot
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 3
                                anchors.rightMargin: 3
                                anchors.bottomMargin: 2
                                height: 26

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.bentoRowRadius
                                    opacity: FilesService.feedbackVisible ? 1.0 : 0.0
                                    visible: opacity > 0.01
                                    color: FilesService.feedbackKind === "error"
                                        ? Theme.dangerSubtle
                                        : (FilesService.feedbackKind === "success" ? Theme.successSubtle : Theme.surfaceSecondary)
                                    border.width: Theme.borderWidth
                                    border.color: FilesService.feedbackKind === "error"
                                        ? Theme.dangerBorder
                                        : (FilesService.feedbackKind === "success" ? Theme.successBorder : Theme.railModuleBorder)

                                    Behavior on opacity {
                                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }

                                    UiText {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        verticalAlignment: Text.AlignVCenter
                                        role: "micro"
                                        font.weight: Font.Medium
                                        text: FilesService.feedbackText
                                        color: FilesService.feedbackKind === "error"
                                            ? Theme.danger
                                            : (FilesService.feedbackKind === "success" ? Theme.success : Theme.textSecondary)
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // ====================================================
                        // RIGHT PANEL: Elevated rounded card (Toolbar + Content + Status)
                        // ====================================================
                        Rectangle {
                            width: parent.width - sidebarCard.width - Theme.bentoSpacing
                            height: parent.height
                            radius: Theme.bentoCardRadius
                            color: Theme.railModuleBg
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline

                            Column {
                                anchors.fill: parent
                                spacing: 0

                                // 40px Toolbar (integrated top band with 1px bottom hairline)
                                Rectangle {
                                    id: toolbarCard
                                    width: parent.width
                                    height: 40
                                    radius: 0
                                    color: "transparent"
                                    border.width: 0

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 1
                                        color: Theme.borderHairline
                                    }

                                DragHandler {
                                    target: null
                                    onActiveChanged: if (active) win.startSystemMove()
                                }

                                Row {
                                    id: navLeftRow
                                    anchors.left: parent.left
                                    anchors.leftMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2

                                    // Back
                                    Rectangle {
                                        width: 26; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                        opacity: FilesService.backStack.length > 0 ? 1.0 : 0.35
                                        StateOverlay { hovered: backM.containsMouse && FilesService.backStack.length > 0; pressed: backM.pressed }
                                        Icon { anchors.centerIn: parent; name: "arrow-left"; size: 14; color: Theme.textPrimary }
                                        MouseArea { id: backM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FilesService.goBack() }
                                    }
                                    // Forward
                                    Rectangle {
                                        width: 26; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                        opacity: FilesService.forwardStack.length > 0 ? 1.0 : 0.35
                                        StateOverlay { hovered: fwdM.containsMouse && FilesService.forwardStack.length > 0; pressed: fwdM.pressed }
                                        Icon { anchors.centerIn: parent; name: "arrow-right"; size: 14; color: Theme.textPrimary }
                                        MouseArea { id: fwdM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FilesService.goForward() }
                                    }
                                    // Up
                                    Rectangle {
                                        width: 26; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                        opacity: FilesService.currentPath !== "/" ? 1.0 : 0.35
                                        StateOverlay { hovered: upM.containsMouse && FilesService.currentPath !== "/"; pressed: upM.pressed }
                                        Icon { anchors.centerIn: parent; name: "arrow-up"; size: 14; color: Theme.textPrimary }
                                        MouseArea { id: upM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FilesService.goUp() }
                                    }
                                }

                                // Breadcrumbs OR Editable Path bar
                                Rectangle {
                                    id: pathBox
                                    anchors.left: navLeftRow.right
                                    anchors.leftMargin: 6
                                    anchors.right: toolRightRow.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 26
                                    radius: Theme.bentoRowRadius
                                    color: Theme.surfaceSecondary
                                    border.width: win.editingPath ? 1.5 : Theme.borderWidth
                                    border.color: win.editingPath ? Theme.accent : Theme.railModuleBorder
                                    clip: true

                                    // Click empty area to switch to editable path
                                    MouseArea {
                                        visible: !win.editingPath
                                        anchors.fill: parent
                                        cursorShape: Qt.IBeamCursor
                                        onClicked: {
                                            win.pathDraft = FilesService.currentPath;
                                            win.editingPath = true;
                                            Qt.callLater(function() {
                                                pathInput.forceActiveFocus();
                                                pathInput.selectAll();
                                            });
                                        }
                                    }

                                    Row {
                                        visible: !win.editingPath
                                        anchors.left: parent.left
                                        anchors.leftMargin: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2

                                        Repeater {
                                            model: win.breadcrumbs

                                            delegate: Row {
                                                required property var modelData
                                                required property int index
                                                spacing: 2

                                                UiText {
                                                    visible: index > 1
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    role: "micro"
                                                    text: "/"
                                                    color: Theme.textMuted
                                                }

                                                Rectangle {
                                                    height: 20
                                                    width: crumbTxt.implicitWidth + 8
                                                    radius: 4
                                                    color: "transparent"

                                                    StateOverlay { hovered: crumbM.containsMouse; pressed: crumbM.pressed }

                                                    UiText {
                                                        id: crumbTxt
                                                        anchors.centerIn: parent
                                                        role: "caption"
                                                        font.weight: index === win.breadcrumbs.length - 1 ? Font.DemiBold : Font.Normal
                                                        text: modelData.label
                                                        color: index === win.breadcrumbs.length - 1 ? Theme.textPrimary : Theme.textSecondary
                                                    }

                                                    MouseArea {
                                                        id: crumbM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            keyHandler.forceActiveFocus();
                                                            FilesService.navigate(modelData.path, true);
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    TextInput {
                                        id: pathInput
                                        visible: win.editingPath
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        verticalAlignment: TextInput.AlignVCenter
                                        renderType: Theme.fontRenderType
                                        color: Theme.textPrimary
                                        selectionColor: Theme.surfaceActive
                                        selectedTextColor: Theme.textOnActive
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        text: win.pathDraft
                                        onTextChanged: win.pathDraft = text
                                        onAccepted: {
                                            win.editingPath = false;
                                            FilesService.navigate(text.trim(), true);
                                            keyHandler.forceActiveFocus();
                                        }
                                        onActiveFocusChanged: {
                                            if (!activeFocus && win.editingPath) {
                                                win.editingPath = false;
                                            }
                                        }
                                    }
                                }

                                // Right controls: Filter + Hidden + View + New Folder + Empty Trash + Close
                                Row {
                                    id: toolRightRow
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4

                                    Rectangle {
                                        width: (filterInput.activeFocus || filterInput.text.length > 0) ? 204 : 148
                                        height: 26
                                        radius: Theme.bentoRowRadius
                                        color: Theme.surfaceSecondary
                                        border.width: filterInput.activeFocus ? 1.5 : Theme.borderWidth
                                        border.color: filterInput.activeFocus ? Theme.accent : Theme.railModuleBorder

                                        Behavior on width {
                                            enabled: Theme.motionEnabled
                                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                        }

                                        Icon {
                                            id: fIco
                                            anchors.left: parent.left
                                            anchors.leftMargin: 7
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: "search"
                                            size: 12
                                            color: FilesService.searching ? Theme.accent : Theme.textMuted
                                        }

                                        UiText {
                                            visible: filterInput.text.length === 0
                                            anchors.left: fIco.right
                                            anchors.leftMargin: 5
                                            anchors.verticalCenter: parent.verticalCenter
                                            role: "micro"
                                            text: Strings.filesFilterPlaceholder
                                            color: Theme.textMuted
                                        }

                                        TextInput {
                                            id: filterInput
                                            anchors.left: fIco.right
                                            anchors.leftMargin: 5
                                            anchors.right: filterClearBtn.visible ? filterClearBtn.left : parent.right
                                            anchors.rightMargin: filterClearBtn.visible ? 2 : 6
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            verticalAlignment: TextInput.AlignVCenter
                                            renderType: Theme.fontRenderType
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            clip: true
                                            text: FilesService.filterQuery
                                            onTextChanged: FilesService.filterQuery = text
                                            onAccepted: keyHandler.forceActiveFocus()
                                            Keys.onEscapePressed: {
                                                filterInput.text = "";
                                                keyHandler.forceActiveFocus();
                                            }
                                            Keys.onDownPressed: keyHandler.forceActiveFocus()
                                        }

                                        Rectangle {
                                            id: filterClearBtn
                                            visible: filterInput.text.length > 0
                                            anchors.right: parent.right
                                            anchors.rightMargin: 3
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 18
                                            height: 18
                                            radius: 4
                                            color: filterClearM.containsMouse ? Theme.accentSubtle : "transparent"

                                            Icon {
                                                anchors.centerIn: parent
                                                name: "x"
                                                size: 11
                                                color: filterClearM.containsMouse ? Theme.accent : Theme.textMuted
                                            }

                                            MouseArea {
                                                id: filterClearM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    filterInput.text = "";
                                                    keyHandler.forceActiveFocus();
                                                }
                                            }
                                        }
                                    }

                                    // Empty trash button (visible only in Trash)
                                    ActionButton {
                                        visible: FilesService.isTrash && FilesService.items.length > 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: "small"
                                        text: Strings.filesEmptyTrashBtn
                                        onClicked: {
                                            win.modalKind = "emptyTrash";
                                        }
                                    }

                                    // Sort menu (name / date / size / type)
                                    Rectangle {
                                        id: sortBtn
                                        width: 26; height: 26; radius: Theme.bentoRowRadius
                                        color: win.sortMenuOpen ? Theme.accentSubtle : "transparent"
                                        border.width: win.sortMenuOpen ? Theme.borderWidth : 0
                                        border.color: Theme.accentBorder
                                        StateOverlay { hovered: sortM.containsMouse; pressed: sortM.pressed; activeSurface: win.sortMenuOpen }
                                        Icon { anchors.centerIn: parent; name: "arrow-up-down"; size: 14; color: win.sortMenuOpen ? Theme.accent : Theme.textSecondary }
                                        MouseArea { id: sortM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.sortMenuOpen ? (win.sortMenuOpen = false) : win.openSortMenu(sortBtn) }
                                    }

                                    // Toggle hidden files
                                    Rectangle {
                                        width: 26; height: 26; radius: Theme.bentoRowRadius
                                        color: FilesService.showHidden ? Theme.accentSubtle : "transparent"
                                        border.width: FilesService.showHidden ? Theme.borderWidth : 0
                                        border.color: Theme.accentBorder
                                        StateOverlay { hovered: hidM.containsMouse; pressed: hidM.pressed; activeSurface: FilesService.showHidden }
                                        Icon { anchors.centerIn: parent; name: FilesService.showHidden ? "eye" : "eye-off"; size: 14; color: FilesService.showHidden ? Theme.accent : Theme.textSecondary }
                                        MouseArea { id: hidM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FilesService.toggleHidden() }
                                    }

                                    // Toggle List / Grid
                                    Rectangle {
                                        width: 26; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                        StateOverlay { hovered: viewM.containsMouse; pressed: viewM.pressed }
                                        Icon { anchors.centerIn: parent; name: FilesService.viewMode === "list" ? "layout-grid" : "layout-list"; size: 14; color: Theme.textSecondary }
                                        MouseArea { id: viewM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FilesService.toggleViewMode() }
                                    }

                                    // New folder
                                    Rectangle {
                                        visible: !FilesService.isTrash
                                        width: 26; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                        StateOverlay { hovered: mkM.containsMouse; pressed: mkM.pressed }
                                        Icon { anchors.centerIn: parent; name: "folder-plus"; size: 14; color: Theme.textSecondary }
                                        MouseArea { id: mkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.openMkdirDialog() }
                                    }
                                }
                            }

                            // Main Content Area (ListView / GridView, zero duplicate outer border)
                            Rectangle {
                                id: contentCard
                                width: parent.width
                                height: parent.height - 40 - 30
                                radius: 0
                                color: "transparent"
                                border.width: 0
                                clip: true

                                // Background left-click clears selection and restores keyboard focus
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton
                                    onClicked: {
                                        win.closeContextMenu();
                                        FilesService.selectedPaths = [];
                                        FilesService.focusIndex = -1;
                                        FilesService.anchorIndex = -1;
                                        keyHandler.forceActiveFocus();
                                    }
                                }

                                // Sober Empty State
                                Column {
                                    visible: !FilesService.loading && FilesService.filteredItems.length === 0
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Icon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        name: "folder"
                                        size: 28
                                        color: Theme.textMuted
                                    }

                                    UiText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        role: "body"
                                        text: FilesService.searching
                                            ? Strings.filesSearching
                                            : (FilesService.filterQuery.trim().length > 0
                                                ? Strings.filesNoMatches
                                                : Strings.filesEmptyFolder)
                                        color: Theme.textMuted
                                    }
                                }

                                // LIST VIEW MODE
                                ListView {
                                    id: fileListView
                                    visible: FilesService.viewMode === "list" && FilesService.filteredItems.length > 0
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    clip: true
                                    spacing: 2
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: FilesService.filteredItems

                                    readonly property bool scrollable: contentHeight > height + 2

                                    ScrollBar.vertical: ScrollBar {
                                        policy: fileListView.scrollable ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                                        width: 6
                                        background: Item {}
                                        contentItem: Rectangle {
                                            implicitWidth: 4
                                            radius: 2
                                            color: Theme.textMuted
                                            opacity: 0.42
                                        }
                                    }

                                    delegate: Rectangle {
                                        id: fRow
                                        required property var modelData
                                        required property int index
                                        readonly property bool selected: FilesService.selectedPaths.indexOf(modelData.path) !== -1
                                        readonly property bool isSvgFile: Boolean(modelData && modelData.path) && String(modelData.path).toLowerCase().endsWith(".svg")
                                        readonly property bool showThumb: modelData.isImage && modelData.size > 0 && modelData.size <= (isSvgFile ? 2 * 1024 * 1024 : 20 * 1024 * 1024)

                                        readonly property bool hasSubPath: Boolean(modelData && modelData.relDir && modelData.relDir.length > 0)

                                        width: fileListView.width - (fileListView.scrollable ? 8 : 0)
                                        height: hasSubPath ? 42 : 34
                                        radius: Theme.bentoRowRadius
                                        color: selected ? Theme.accentSubtle : "transparent"

                                        StateOverlay {
                                            hovered: fRowMouse.containsMouse
                                            pressed: fRowMouse.pressed
                                            activeSurface: fRow.selected
                                        }

                                        // Icon or async 24x24 thumbnail
                                        Item {
                                            id: rowIconBox
                                            anchors.left: parent.left
                                            anchors.leftMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 24
                                            height: 24

                                            Image {
                                                id: rowThumb
                                                anchors.fill: parent
                                                visible: fRow.showThumb && status === Image.Ready
                                                source: fRow.showThumb ? FilesService.pathToFileUrl(fRow.modelData.path) : ""
                                                sourceSize: Qt.size(Math.round(24 * win.dpr), Math.round(24 * win.dpr))
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: false
                                                smooth: true
                                            }

                                            Icon {
                                                anchors.centerIn: parent
                                                visible: !rowThumb.visible
                                                name: FilesService.iconForCategory(fRow.modelData.mimeCategory)
                                                size: 16
                                                color: fRow.selected
                                                    ? Theme.accent
                                                    : (fRow.modelData.isDir ? Theme.textPrimary : Theme.textSecondary)
                                            }
                                        }

                                        Column {
                                            anchors.left: rowIconBox.right
                                            anchors.leftMargin: 8
                                            anchors.right: rowMetaRow.left
                                            anchors.rightMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 1

                                            UiText {
                                                width: parent.width
                                                role: "body"
                                                font.weight: fRow.modelData.isDir ? Font.DemiBold : Font.Normal
                                                text: fRow.modelData.name
                                                color: Theme.textPrimary
                                                elide: Text.ElideRight
                                            }

                                            UiText {
                                                visible: fRow.hasSubPath
                                                width: parent.width
                                                role: "micro"
                                                text: fRow.hasSubPath ? fRow.modelData.relDir : ""
                                                color: Theme.textMuted
                                                elide: Text.ElideMiddle
                                            }
                                        }

                                        Row {
                                            id: rowMetaRow
                                            anchors.right: parent.right
                                            anchors.rightMargin: 10
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 12

                                            Rectangle {
                                                visible: fRow.modelData.isArchive
                                                anchors.verticalCenter: parent.verticalCenter
                                                height: 18
                                                width: archBadgeTxt.implicitWidth + 10
                                                radius: 4
                                                color: fRow.selected ? Theme.accentSubtle : Theme.surfaceSecondary
                                                border.width: fRow.selected ? Theme.borderWidth : 0
                                                border.color: Theme.accentBorder

                                                UiText {
                                                    id: archBadgeTxt
                                                    anchors.centerIn: parent
                                                    role: "micro"
                                                    text: Strings.filesArchiveBadge
                                                    color: fRow.selected ? Theme.accent : Theme.textMuted
                                                }
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 64
                                                horizontalAlignment: Text.AlignRight
                                                role: "micro"
                                                tabular: true
                                                text: fRow.modelData.isDir ? "—" : FilesService.formatSize(fRow.modelData.size)
                                                color: fRow.selected ? Theme.textOnActiveMuted : Theme.textMuted
                                            }

                                            UiText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 82
                                                horizontalAlignment: Text.AlignRight
                                                role: "micro"
                                                tabular: true
                                                text: FilesService.formatMtime(fRow.modelData.mtime)
                                                color: fRow.selected ? Theme.textOnActiveMuted : Theme.textMuted
                                            }
                                        }

                                        MouseArea {
                                            id: fRowMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: function(mouse) {
                                                win.closeContextMenu();
                                                keyHandler.forceActiveFocus();
                                                if (mouse.modifiers & Qt.ShiftModifier) {
                                                    FilesService.selectRangeTo(fRow.index);
                                                } else if (mouse.modifiers & Qt.ControlModifier) {
                                                    FilesService.toggleSelect(fRow.modelData.path, fRow.index);
                                                } else {
                                                    FilesService.selectSingle(fRow.modelData.path, fRow.index);
                                                }
                                            }
                                            onDoubleClicked: function(mouse) {
                                                if (mouse.button === Qt.LeftButton) {
                                                    win.closeContextMenu();
                                                    if (fRow.modelData.isArchive) {
                                                        FilesService.extractArchive(fRow.modelData.path, FilesService.currentPath, "");
                                                    } else {
                                                        FilesService.openItem(fRow.modelData);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // GRID VIEW MODE (scales smoothly with FilesService.zoomLevel 1..4)
                                GridView {
                                    id: fileGridView
                                    visible: FilesService.viewMode === "grid" && FilesService.filteredItems.length > 0
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    clip: true
                                    readonly property int zLvl: Math.max(1, FilesService.zoomLevel)
                                    readonly property int thumbPx: zLvl === 1 ? 36 : (zLvl === 2 ? 48 : (zLvl === 3 ? 68 : 92))
                                    readonly property int iconPx: zLvl === 1 ? 30 : (zLvl === 2 ? 38 : (zLvl === 3 ? 52 : 64))
                                    cellWidth: zLvl === 1 ? 96 : (zLvl === 2 ? 116 : (zLvl === 3 ? 144 : 176))
                                    cellHeight: zLvl === 1 ? 90 : (zLvl === 2 ? 108 : (zLvl === 3 ? 134 : 164))
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: FilesService.filteredItems

                                    readonly property bool scrollable: contentHeight > height + 2

                                    ScrollBar.vertical: ScrollBar {
                                        policy: fileGridView.scrollable ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                                        width: 6
                                        background: Item {}
                                        contentItem: Rectangle {
                                            implicitWidth: 4
                                            radius: 2
                                            color: Theme.textMuted
                                            opacity: 0.42
                                        }
                                    }

                                    delegate: Item {
                                        id: gCell
                                        required property var modelData
                                        required property int index
                                        readonly property bool selected: FilesService.selectedPaths.indexOf(modelData.path) !== -1
                                        readonly property bool isSvgFile: Boolean(modelData && modelData.path) && String(modelData.path).toLowerCase().endsWith(".svg")
                                        readonly property bool showThumb: modelData.isImage && modelData.size > 0 && modelData.size <= (isSvgFile ? 2 * 1024 * 1024 : 20 * 1024 * 1024)

                                        width: fileGridView.cellWidth
                                        height: fileGridView.cellHeight

                                        Rectangle {
                                            anchors.fill: parent
                                            anchors.margins: 3
                                            radius: Theme.bentoRowRadius
                                            color: gCell.selected ? Theme.accentSubtle : Theme.surfaceSecondary
                                            border.width: gCell.selected ? Theme.borderWidth : 0
                                            border.color: Theme.accentBorder

                                            readonly property string fileExt: {
                                                if (gCell.modelData.isDir || gCell.showThumb) return "";
                                                const n = gCell.modelData.name || "";
                                                const dot = n.lastIndexOf(".");
                                                if (dot <= 0 || dot >= n.length - 1) return "";
                                                const ext = n.slice(dot).toLowerCase();
                                                return ext.length <= 6 ? ext : "";
                                            }

                                            StateOverlay {
                                                hovered: gMouse.containsMouse
                                                pressed: gMouse.pressed
                                                activeSurface: gCell.selected
                                            }

                                            // Discreet extension badge for non-thumbnail files in Grid View
                                            Rectangle {
                                                visible: parent.fileExt.length > 0
                                                anchors.top: parent.top
                                                anchors.right: parent.right
                                                anchors.topMargin: 5
                                                anchors.rightMargin: 5
                                                height: 15
                                                implicitWidth: extBadgeTxt.implicitWidth + 6
                                                radius: 4
                                                color: gCell.selected ? Theme.surfaceTrack : Theme.surfaceBase
                                                z: 2

                                                UiText {
                                                    id: extBadgeTxt
                                                    anchors.centerIn: parent
                                                    role: "micro"
                                                    mono: true
                                                    font.pointSize: 8.5 * 0.75
                                                    text: parent.parent.fileExt
                                                    color: gCell.selected ? Theme.textOnActiveMuted : Theme.textMuted
                                                }
                                            }

                                            Column {
                                                anchors.centerIn: parent
                                                width: parent.width - 12
                                                spacing: 6

                                                Item {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: fileGridView.thumbPx
                                                    height: fileGridView.thumbPx

                                                    Image {
                                                        id: gThumb
                                                        anchors.fill: parent
                                                        visible: gCell.showThumb && status === Image.Ready
                                                        source: gCell.showThumb ? FilesService.pathToFileUrl(gCell.modelData.path) : ""
                                                        sourceSize: Qt.size(Math.round(fileGridView.thumbPx * win.dpr), Math.round(fileGridView.thumbPx * win.dpr))
                                                        fillMode: Image.PreserveAspectCrop
                                                        asynchronous: true
                                                        cache: false
                                                        smooth: true
                                                    }

                                                    Icon {
                                                        anchors.centerIn: parent
                                                        visible: !gThumb.visible
                                                        name: FilesService.iconForCategory(gCell.modelData.mimeCategory)
                                                        size: fileGridView.iconPx
                                                        color: gCell.selected
                                                            ? Theme.accent
                                                            : (gCell.modelData.isDir ? Theme.textPrimary : Theme.textSecondary)
                                                    }
                                                }

                                                UiText {
                                                    width: parent.width
                                                    horizontalAlignment: Text.AlignHCenter
                                                    role: "micro"
                                                    font.weight: gCell.modelData.isDir ? Font.DemiBold : Font.Normal
                                                    text: gCell.modelData.name
                                                    color: Theme.textPrimary
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: gMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: function(mouse) {
                                                    win.closeContextMenu();
                                                    keyHandler.forceActiveFocus();
                                                    if (mouse.modifiers & Qt.ShiftModifier) {
                                                        FilesService.selectRangeTo(gCell.index);
                                                    } else if (mouse.modifiers & Qt.ControlModifier) {
                                                        FilesService.toggleSelect(gCell.modelData.path, gCell.index);
                                                    } else {
                                                        FilesService.selectSingle(gCell.modelData.path, gCell.index);
                                                    }
                                                }
                                                onDoubleClicked: function(mouse) {
                                                    if (mouse.button === Qt.LeftButton) {
                                                        win.closeContextMenu();
                                                        if (gCell.modelData.isArchive) {
                                                            FilesService.extractArchive(gCell.modelData.path, FilesService.currentPath, "");
                                                        } else {
                                                            FilesService.openItem(gCell.modelData);
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Ceramic Bento right-click drag marquee visual (translucent fill + crisp border)
                                Rectangle {
                                    visible: marqueeMouse.dragging
                                    z: 23
                                    x: Math.min(marqueeMouse.startX, marqueeMouse.curX)
                                    y: Math.min(marqueeMouse.startY, marqueeMouse.curY)
                                    width: Math.abs(marqueeMouse.curX - marqueeMouse.startX)
                                    height: Math.abs(marqueeMouse.curY - marqueeMouse.startY)
                                    radius: 4
                                    color: Qt.rgba(Theme.stateTint.r, Theme.stateTint.g, Theme.stateTint.b, 0.14)
                                    border.width: 1
                                    border.color: Qt.rgba(Theme.textSecondary.r, Theme.textSecondary.g, Theme.textSecondary.b, 0.55)
                                }

                                // Right-click drag marquee selector (plain right-click opens context menu)
                                MouseArea {
                                    id: marqueeMouse
                                    anchors.fill: parent
                                    z: 24
                                    acceptedButtons: Qt.RightButton
                                    preventStealing: true

                                    property real startX: 0
                                    property real startY: 0
                                    property real curX: 0
                                    property real curY: 0
                                    property bool dragging: false
                                    property var baseSelected: []

                                    function updateMarqueeSelection() {
                                        const x1 = Math.min(startX, curX);
                                        const x2 = Math.max(startX, curX);
                                        const y1 = Math.min(startY, curY);
                                        const y2 = Math.max(startY, curY);
                                        const items = FilesService.filteredItems;
                                        const next = baseSelected.slice();
                                        let lastIdx = -1;

                                        if (FilesService.viewMode === "list") {
                                            const rx1 = 6;
                                            const rx2 = 6 + fileListView.width - (fileListView.scrollable ? 8 : 0);
                                            for (let i = 0; i < items.length; ++i) {
                                                const ry1 = 6 + i * 36 - fileListView.contentY;
                                                const ry2 = ry1 + 34;
                                                if (x1 <= rx2 && x2 >= rx1 && y1 <= ry2 && y2 >= ry1) {
                                                    if (next.indexOf(items[i].path) === -1) next.push(items[i].path);
                                                    lastIdx = i;
                                                }
                                            }
                                        } else {
                                            const cols = Math.max(1, Math.floor(fileGridView.width / fileGridView.cellWidth));
                                            for (let i = 0; i < items.length; ++i) {
                                                const col = i % cols;
                                                const row = Math.floor(i / cols);
                                                const rx1 = 8 + col * fileGridView.cellWidth + 3;
                                                const rx2 = rx1 + fileGridView.cellWidth - 6;
                                                const ry1 = 8 + row * fileGridView.cellHeight - fileGridView.contentY + 3;
                                                const ry2 = ry1 + fileGridView.cellHeight - 6;
                                                if (x1 <= rx2 && x2 >= rx1 && y1 <= ry2 && y2 >= ry1) {
                                                    if (next.indexOf(items[i].path) === -1) next.push(items[i].path);
                                                    lastIdx = i;
                                                }
                                            }
                                        }
                                        FilesService.selectedPaths = next;
                                        if (lastIdx >= 0) {
                                            FilesService.focusIndex = lastIdx;
                                        }
                                    }

                                    onPressed: function(mouse) {
                                        startX = mouse.x;
                                        startY = mouse.y;
                                        curX = mouse.x;
                                        curY = mouse.y;
                                        dragging = false;
                                        baseSelected = (mouse.modifiers & Qt.ControlModifier)
                                            ? FilesService.selectedPaths.slice()
                                            : [];
                                        keyHandler.forceActiveFocus();
                                    }

                                    onPositionChanged: function(mouse) {
                                        curX = Math.max(0, Math.min(width, mouse.x));
                                        curY = Math.max(0, Math.min(height, mouse.y));
                                        if (!dragging && Math.hypot(curX - startX, curY - startY) > 6) {
                                            dragging = true;
                                            win.closeContextMenu();
                                        }
                                        if (dragging) {
                                            updateMarqueeSelection();
                                        }
                                    }

                                    onReleased: function(mouse) {
                                        if (dragging) {
                                            dragging = false;
                                            return;
                                        }
                                        let idx = -1;
                                        if (fileListView.visible) {
                                            idx = fileListView.indexAt(mouse.x - 6, mouse.y - 6 + fileListView.contentY);
                                        } else if (fileGridView.visible) {
                                            idx = fileGridView.indexAt(mouse.x - 8, mouse.y - 8 + fileGridView.contentY);
                                        }
                                        const hitItem = (idx >= 0 && idx < FilesService.filteredItems.length)
                                            ? FilesService.filteredItems[idx]
                                            : null;
                                        const pt = mapToItem(shellCard, mouse.x, mouse.y);
                                        win.openContextMenu(hitItem, pt.x, pt.y);
                                    }

                                    onCanceled: dragging = false
                                }

                                // Top-level Ctrl + wheel zoom overlay above Flickables: 0 (List) <-> 1..4 (Grid S/M/L/XL)
                                Item {
                                    anchors.fill: parent
                                    z: 25

                                    WheelHandler {
                                        acceptedModifiers: Qt.ControlModifier
                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                        onWheel: function(event) {
                                            if (event.angleDelta.y > 0) {
                                                FilesService.zoomIn();
                                            } else if (event.angleDelta.y < 0) {
                                                FilesService.zoomOut();
                                            }
                                            event.accepted = true;
                                        }
                                    }
                                }
                            }

                            // 30px Integrated Bottom Status & Active Task Progress Bar (1px top hairline, no separate box)
                            Rectangle {
                                width: parent.width
                                height: 30
                                radius: 0
                                color: "transparent"
                                border.width: 0

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    height: 1
                                    color: Theme.borderHairline
                                }

                                UiText {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    role: "micro"
                                    tabular: true
                                    color: Theme.textMuted
                                    text: {
                                        const total = FilesService.filteredItems.length;
                                        const sel = FilesService.selectedPaths.length;
                                        let s = total + " " + (total === 1 ? Strings.filesItemsSingular : Strings.filesItemsPlural);
                                        if (sel > 0) {
                                            s += " · " + sel + " " + (sel === 1 ? Strings.filesSelectedSingular : Strings.filesSelectedPlural);
                                        }
                                        if (FilesService.truncated) {
                                            s += " · " + Strings.filesTruncatedNotice;
                                        }
                                        return s;
                                    }
                                }

                                // Active extract/compress progress indicator
                                Row {
                                    visible: FilesService.taskBusy
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8

                                    UiText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        role: "micro"
                                        tabular: true
                                        text: FilesService.taskLabel + " · " + FilesService.taskProgress + "%"
                                        color: Theme.textSecondary
                                    }

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 84
                                        height: 5
                                        radius: 2.5
                                        color: Theme.surfaceTrack

                                        Rectangle {
                                            width: Math.max(4, parent.width * (FilesService.taskProgress / 100.0))
                                            height: parent.height
                                            radius: 2.5
                                            color: Theme.accent
                                        }
                                    }

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 20
                                        width: cancelTaskTxt.implicitWidth + 10
                                        radius: 4
                                        color: Theme.surfaceSecondary
                                        border.width: Theme.borderWidth
                                        border.color: Theme.railModuleBorder

                                        StateOverlay { hovered: cancelTaskM.containsMouse; pressed: cancelTaskM.pressed }

                                        UiText {
                                            id: cancelTaskTxt
                                            anchors.centerIn: parent
                                            role: "micro"
                                            text: Strings.sessionCancel
                                            color: Theme.textPrimary
                                        }

                                        MouseArea {
                                            id: cancelTaskM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FilesService.cancelTask()
                                        }
                                    }
                                }
                            }
                        }
                    }
                    }

                    // ========================================================
                    // INLINE SORT MENU (Ceramic Bento, anchored under the toolbar sort button)
                    // ========================================================
                    MouseArea {
                        visible: win.sortMenuOpen
                        anchors.fill: parent
                        z: 40
                        onClicked: win.sortMenuOpen = false
                    }

                    Rectangle {
                        id: sortMenu
                        visible: win.sortMenuOpen
                        x: win.sortMenuX
                        y: win.sortMenuY
                        width: win.sortMenuWidth
                        height: sortCol.implicitHeight + 10
                        radius: Theme.bentoCardRadius
                        color: Theme.railModuleBg
                        border.width: Theme.borderWidth
                        border.color: Theme.borderFrosted
                        z: 45

                        Column {
                            id: sortCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 5
                            spacing: 2

                            UiText {
                                leftPadding: 8; topPadding: 4; bottomPadding: 2
                                role: "caption"
                                text: Strings.filesSortTitle
                                color: Theme.textSecondary
                            }

                            Repeater {
                                model: [
                                    { key: "name", icon: "type", label: Strings.filesSortName },
                                    { key: "mtime", icon: "calendar", label: Strings.filesSortDate },
                                    { key: "size", icon: "hard-drive", label: Strings.filesSortSize },
                                    { key: "type", icon: "file", label: Strings.filesSortType }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool active: FilesService.sortBy === modelData.key
                                    width: sortCol.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                    StateOverlay { hovered: sortRowM.containsMouse; pressed: sortRowM.pressed; activeSurface: parent.active }
                                    Row {
                                        anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                        Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 14; color: active ? Theme.accent : Theme.textSecondary }
                                        UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; font.weight: active ? Font.DemiBold : Font.Normal; text: modelData.label; color: Theme.textPrimary }
                                    }
                                    // Direction marker on the active key (up = ascending, down = descending)
                                    Icon {
                                        visible: active
                                        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                        name: "arrow-up"; size: 12; color: Theme.accent
                                        rotation: FilesService.sortDesc ? 180 : 0
                                    }
                                    MouseArea {
                                        id: sortRowM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        // Picking the active key again flips the direction
                                        onClicked: {
                                            win.sortMenuOpen = false;
                                            FilesService.setSort(modelData.key);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ========================================================
                    // INLINE CONTEXT MENU (Ceramic Bento)
                    // ========================================================
                    MouseArea {
                        visible: win.ctxOpen
                        anchors.fill: parent
                        z: 40
                        onClicked: win.closeContextMenu()
                    }

                    Rectangle {
                        id: ctxMenu
                        visible: win.ctxOpen
                        x: win.ctxX
                        y: win.ctxY
                        width: 196
                        height: ctxCol.implicitHeight + 10
                        radius: Theme.bentoCardRadius
                        color: Theme.railModuleBg
                        border.width: Theme.borderWidth
                        border.color: Theme.borderFrosted
                        z: 45

                        Column {
                            id: ctxCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 5
                            spacing: 2

                            // Open
                            Rectangle {
                                visible: Boolean(win.ctxItem)
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmOpen.containsMouse; pressed: cmOpen.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "external-link"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxOpen; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmOpen; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const it = win.ctxItem; win.closeContextMenu(); FilesService.openItem(it); } }
                            }

                            // Mount ISO image (read-only via udisks2 loop-setup)
                            Rectangle {
                                visible: Boolean(win.ctxItem && win.ctxItem.name && win.ctxItem.name.toLowerCase().endsWith(".iso"))
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmIso.containsMouse; pressed: cmIso.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "disc"; size: 14; color: Theme.accent }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; font.weight: Font.DemiBold; text: Strings.filesCtxMountIso; color: Theme.textPrimary }
                                }
                                MouseArea {
                                    id: cmIso
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const it = win.ctxItem;
                                        win.closeContextMenu();
                                        if (it && it.path) {
                                            FilesService.mountIso(it.path, it.name);
                                        }
                                    }
                                }
                            }

                            // Extract here (archives only)
                            Rectangle {
                                visible: Boolean(win.ctxItem && win.ctxItem.isArchive)
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmExH.containsMouse; pressed: cmExH.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "package-open"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; font.weight: Font.DemiBold; text: Strings.filesCtxExtractHere; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmExH; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const p = win.ctxItem.path; win.closeContextMenu(); FilesService.extractArchive(p, FilesService.currentPath, ""); } }
                            }

                            // Extract to... (archives only)
                            Rectangle {
                                visible: Boolean(win.ctxItem && win.ctxItem.isArchive)
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmExT.containsMouse; pressed: cmExT.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "folder-plus"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxExtractTo; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmExT; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.openExtractToDialog(win.ctxItem.path) }
                            }

                            // Compress to .zip
                            Rectangle {
                                visible: Boolean(win.ctxItem) && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmZip.containsMouse; pressed: cmZip.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "file-archive"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxCompressZip; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmZip; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const paths = FilesService.selectedPaths.slice(); win.closeContextMenu(); FilesService.compressPaths(paths, ""); } }
                            }

                            Rectangle { visible: Boolean(win.ctxItem); width: parent.width; height: 1; color: Theme.borderHairline }

                            // Copy
                            Rectangle {
                                visible: Boolean(win.ctxItem) && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmCp.containsMouse; pressed: cmCp.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "copy"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxCopy; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmCp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.closeContextMenu(); FilesService.copySelected(); } }
                            }

                            // Cut
                            Rectangle {
                                visible: Boolean(win.ctxItem) && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmCut.containsMouse; pressed: cmCut.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "scissors"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxCut; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmCut; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.closeContextMenu(); FilesService.cutSelected(); } }
                            }

                            // Paste
                            Rectangle {
                                visible: FilesService.clipboardPaths.length > 0 && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmPst.containsMouse; pressed: cmPst.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "clipboard"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxPaste; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmPst; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.closeContextMenu(); FilesService.paste(); } }
                            }

                            // Rename
                            Rectangle {
                                visible: Boolean(win.ctxItem) && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmRn.containsMouse; pressed: cmRn.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "pencil"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxRename; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmRn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.openRenameDialog(win.ctxItem) }
                            }

                            // Copy path
                            Rectangle {
                                visible: Boolean(win.ctxItem)
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmPath.containsMouse; pressed: cmPath.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "copy"; size: 14; color: Theme.textSecondary }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxCopyPath; color: Theme.textPrimary }
                                }
                                MouseArea { id: cmPath; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const p = win.ctxItem.path; win.closeContextMenu(); FilesService.copyPathToClipboard(p); } }
                            }

                            // Restore (Trash only)
                            Rectangle {
                                visible: Boolean(win.ctxItem) && FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmRes.containsMouse; pressed: cmRes.pressed }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "rotate-ccw"; size: 14; color: Theme.success }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; text: Strings.filesCtxRestore; color: Theme.success }
                                }
                                MouseArea { id: cmRes; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const paths = FilesService.selectedPaths.slice(); win.closeContextMenu(); FilesService.restoreTrashPaths(paths); } }
                            }

                            Rectangle { visible: Boolean(win.ctxItem) && !FilesService.isTrash; width: parent.width; height: 1; color: Theme.borderHairline }

                            // Move to Trash
                            Rectangle {
                                visible: Boolean(win.ctxItem) && !FilesService.isTrash
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmTr.containsMouse; pressed: cmTr.pressed; tintColor: Theme.danger }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "trash-2"; size: 14; color: Theme.danger }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; font.weight: Font.Medium; text: Strings.filesCtxTrash; color: Theme.danger }
                                }
                                MouseArea { id: cmTr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const paths = FilesService.selectedPaths.slice(); win.closeContextMenu(); FilesService.trashPaths(paths); } }
                            }

                            // Permanent Delete (Shift + Delete)
                            Rectangle {
                                visible: Boolean(win.ctxItem)
                                width: parent.width; height: 26; radius: Theme.bentoRowRadius; color: "transparent"
                                StateOverlay { hovered: cmPerm.containsMouse; pressed: cmPerm.pressed; tintColor: Theme.danger }
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "trash-2"; size: 14; color: Theme.danger }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "caption"; font.weight: Font.Medium; text: Strings.filesCtxDeletePerm; color: Theme.danger }
                                }
                                MouseArea { id: cmPerm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.closeContextMenu(); win.modalKind = "deletePerm"; } }
                            }
                        }
                    }

                    // ========================================================
                    // INLINE MODAL DIALOGS (Mkdir / Rename / ExtractTo / EmptyTrash / Password / ExecWarn)
                    // ========================================================
                    Rectangle {
                        visible: win.modalKind.length > 0
                            || FilesService.pendingExecPath.length > 0
                            || FilesService.pendingPasswordArchive.length > 0
                        anchors.fill: parent
                        radius: Theme.bentoCardRadius
                        color: Theme.captureVeil
                        z: 60

                        MouseArea {
                            anchors.fill: parent
                            onClicked: win.cancelOverlays()
                        }

                        // Text input / confirm modal (mkdir, rename, extractTo, emptyTrash, deletePerm)
                        Rectangle {
                            id: modalCard
                            readonly property bool isConfirmModal: win.modalKind === "emptyTrash" || win.modalKind === "deletePerm"
                            visible: win.modalKind.length > 0
                            anchors.centerIn: parent
                            width: 360
                            height: modalCol.implicitHeight + 24
                            radius: Theme.bentoCardRadius
                            color: Theme.railModuleBg
                            border.width: Theme.borderWidth
                            border.color: Theme.borderFrosted

                            MouseArea { anchors.fill: parent; onClicked: {} }

                            Column {
                                id: modalCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 10

                                UiText {
                                    role: "title"
                                    text: win.modalKind === "mkdir" ? Strings.filesNewFolderTitle
                                        : (win.modalKind === "rename" ? Strings.filesRenameTitle
                                        : (win.modalKind === "extractTo" ? Strings.filesExtractToTitle
                                        : (win.modalKind === "deletePerm" ? Strings.filesPermDeleteTitle : Strings.filesEmptyTrashTitle)))
                                    color: Theme.textPrimary
                                }

                                UiText {
                                    visible: modalCard.isConfirmModal
                                    width: parent.width
                                    role: "caption"
                                    text: win.modalKind === "deletePerm" ? Strings.filesPermDeleteDesc : Strings.filesEmptyTrashDesc
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                }

                                TextField {
                                    id: modalField
                                    visible: !modalCard.isConfirmModal
                                    width: parent.width
                                    fieldHeight: 28
                                    fontSize: Theme.fontSizeSm
                                    error: win.modalInput.length > 0 && win.modalNameInvalid
                                    placeholder: win.modalKind === "mkdir" ? Strings.filesNewFolderPlaceholder
                                        : (win.modalKind === "extractTo" ? Strings.filesExtractToPlaceholder : "")
                                    text: win.modalInput
                                    onTextChanged: win.modalInput = text
                                    onAccepted: win.submitModal()
                                    onEscaped: win.cancelOverlays()
                                }

                                UiText {
                                    visible: !modalCard.isConfirmModal && win.modalInput.length > 0 && win.modalNameInvalid
                                    width: parent.width
                                    role: "micro"
                                    text: Strings.filesInvalidNameHint
                                    color: Theme.danger
                                    wrapMode: Text.WordWrap
                                }

                                Row {
                                    anchors.right: parent.right
                                    spacing: 6

                                    ActionButton {
                                        size: "small"
                                        text: Strings.sessionCancel
                                        onClicked: win.cancelOverlays()
                                    }

                                    ActionButton {
                                        size: "small"
                                        variant: modalCard.isConfirmModal ? "dangerConfirm" : "primary"
                                        enabled: modalCard.isConfirmModal || (!win.modalNameInvalid && win.modalInput.trim().length > 0)
                                        text: win.modalKind === "mkdir" ? Strings.filesCreateBtn
                                            : (win.modalKind === "extractTo" ? Strings.filesExtractBtn
                                            : (modalCard.isConfirmModal ? Strings.sessionConfirm : Strings.settingsKbSaveBtn))
                                        onClicked: win.submitModal()
                                    }
                                }
                            }
                        }

                        // Encrypted archive password prompt (sent via stdin, never argv)
                        Rectangle {
                            visible: FilesService.pendingPasswordArchive.length > 0
                            onVisibleChanged: {
                                if (visible) {
                                    Qt.callLater(function() {
                                        pwField.forceActiveFocus();
                                    });
                                }
                            }
                            anchors.centerIn: parent
                            width: 360
                            height: pwCol.implicitHeight + 24
                            radius: Theme.bentoCardRadius
                            color: Theme.railModuleBg
                            border.width: Theme.borderWidth
                            border.color: Theme.borderFrosted

                            MouseArea { anchors.fill: parent; onClicked: {} }

                            Column {
                                id: pwCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 10

                                UiText { role: "title"; text: Strings.filesPasswordTitle; color: Theme.textPrimary }
                                UiText { width: parent.width; role: "caption"; text: Strings.filesPasswordDesc; color: Theme.textSecondary; wrapMode: Text.WordWrap }

                                TextField {
                                    id: pwField
                                    width: parent.width
                                    fieldHeight: 28
                                    fontSize: Theme.fontSizeSm
                                    password: true
                                    placeholder: Strings.filesPasswordPlaceholder
                                    text: win.modalPassword
                                    onTextChanged: win.modalPassword = text
                                    onAccepted: {
                                        const arch = FilesService.pendingPasswordArchive;
                                        const dest = FilesService.pendingPasswordDest;
                                        const pw = win.modalPassword;
                                        FilesService.pendingPasswordArchive = "";
                                        FilesService.pendingPasswordDest = "";
                                        win.modalPassword = "";
                                        FilesService.extractArchive(arch, dest, pw);
                                    }
                                    onEscaped: win.cancelOverlays()
                                }

                                Row {
                                    anchors.right: parent.right
                                    spacing: 6
                                    ActionButton { size: "small"; text: Strings.sessionCancel; onClicked: win.cancelOverlays() }
                                    ActionButton {
                                        size: "small"
                                        variant: "primary"
                                        enabled: win.modalPassword.length > 0
                                        text: Strings.filesExtractBtn
                                        onClicked: {
                                            const arch = FilesService.pendingPasswordArchive;
                                            const dest = FilesService.pendingPasswordDest;
                                            const pw = win.modalPassword;
                                            FilesService.pendingPasswordArchive = "";
                                            FilesService.pendingPasswordDest = "";
                                            win.modalPassword = "";
                                            FilesService.extractArchive(arch, dest, pw);
                                        }
                                    }
                                }
                            }
                        }

                        // Executable file security confirmation
                        Rectangle {
                            visible: FilesService.pendingExecPath.length > 0
                            anchors.centerIn: parent
                            width: 380
                            height: exCol.implicitHeight + 24
                            radius: Theme.bentoCardRadius
                            color: Theme.railModuleBg
                            border.width: Theme.borderWidth
                            border.color: Theme.warningBorder

                            MouseArea { anchors.fill: parent; onClicked: {} }

                            Column {
                                id: exCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 10

                                Row {
                                    spacing: 8
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "alert-triangle"; size: 16; color: Theme.warning }
                                    UiText { anchors.verticalCenter: parent.verticalCenter; role: "title"; text: Strings.filesExecWarnTitle; color: Theme.textPrimary }
                                }

                                UiText {
                                    width: parent.width
                                    role: "caption"
                                    text: FilesService.pendingExecName + "\n" + Strings.filesExecWarnDesc
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                }

                                Row {
                                    anchors.right: parent.right
                                    spacing: 6
                                    ActionButton { size: "small"; text: Strings.sessionCancel; onClicked: win.cancelOverlays() }
                                    ActionButton {
                                        size: "small"
                                        text: Strings.filesExecOpenAnyway
                                        onClicked: FilesService.openExecutableConfirmed(FilesService.pendingExecPath)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
