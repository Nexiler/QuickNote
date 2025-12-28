import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QuickNote.Data 1.0

Window {
    id: root
    width: 360
    height: 450
    title: "QuickNote"

    // --- DAEMON MODE ---
    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    property bool isCreatingNew: false
    property bool hasUnsavedChanges: false

    onVisibleChanged: {
        if (visible) {
            searchBar.forceActiveFocus()
            searchBar.text = ""
            notesModel.applyFilter("")
            viewStack.currentIndex = 0
            confirmDialog.visible = false
        }
    }

    // --- CTRL SHORTCUTS ---
    Shortcut { sequence: "Ctrl+N"; onActivated: root.startNewNote() }
    Shortcut { sequence: "Ctrl+S"; onActivated: root.saveCurrentNote() }
    Shortcut { sequence: "Ctrl+R"; onActivated: { appController.reloadConfig(); console.log("Config Reloaded") } }
    Shortcut { sequence: "Ctrl+Q"; onActivated: confirmDialog.show("Quit Application?", "quit") }

    // SMART DELETE
    Shortcut {
        sequence: "Ctrl+D"
        onActivated: {
            if (viewStack.currentIndex === 0 && listView.count > 0) {
                confirmDialog.show("Delete '" + listView.currentItem.noteTitle + "'?", "delete_list")
            } else if (viewStack.currentIndex === 1) {
                if (root.isCreatingNew) root.closeEditor()
                else confirmDialog.show("Delete '" + editorTitle.text + "'?", "delete_editor")
            }
        }
    }

    // ESC: EXIT / BACK
    Shortcut {
        sequence: "Esc"
        onActivated: {
            if (confirmDialog.visible) {
                confirmDialog.close()
                return
            }
            // Acts as "Back" if in Editor, or "Hide" if in List
            if (viewStack.currentIndex === 1) root.attemptCloseEditor()
            else root.hide()
        }
    }

    Connections {
        target: appController
        function onRequestToggle() {
            if (root.visible && root.activeFocusItem) root.hide()
            else {
                root.show()
                root.raise()
                root.requestActivate()
                searchBar.forceActiveFocus()
            }
        }
    }

    property color bgDark: "#D91e1e2e"
    property color bgSidebar: "#CC181825"
    property color accent: "#89b4fa"
    property color textMain: "#cdd6f4"
    property color textDim: "#bac2de"
    property color statusSaved: "#a6e3a1"
    property color statusUnsaved: "#fab387"
    property color statusNew: "#89b4fa"
    property color overlay: "#20ffffff"

    NoteModel { id: notesModel }

    Rectangle {
        id: background
        anchors.fill: parent
        color: bgDark
        radius: 20
        border.color: "#33ffffff"
        border.width: 1
        clip: true

        StackLayout {
            id: viewStack
            anchors.fill: parent
            anchors.margins: 1
            currentIndex: 0

            // === VIEW 1: SEARCH & LIST ===
            ColumnLayout {
                spacing: 0

                // --- TOP CONTENT (Search + List) ---
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 25
                    spacing: 20

                    Item {
                        Layout.fillWidth: true; Layout.preferredHeight: 50; Layout.topMargin: 20; Layout.leftMargin: 20; Layout.rightMargin: 20
                        TextField {
                            id: searchBar
                            anchors.fill: parent
                            placeholderText: "Search... (Ctrl+N)"
                            placeholderTextColor: "#90ffffff"
                            font.pixelSize: 18; color: textMain
                            focus: true; selectByMouse: true
                            background: Rectangle {
                                color: "transparent"
                                Rectangle { width: parent.width; height: 2; anchors.bottom: parent.bottom; color: searchBar.activeFocus ? accent : "#30ffffff" }
                            }
                            onTextChanged: notesModel.applyFilter(text)
                            Keys.onDownPressed: listView.incrementCurrentIndex()
                            Keys.onUpPressed: listView.decrementCurrentIndex()
                            Keys.onReturnPressed: { if (listView.count > 0) root.openExistingNote(listView.currentItem.noteTitle, listView.currentItem.noteBody) }
                        }
                    }

                    ListView {
                        id: listView
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.leftMargin: 20; Layout.rightMargin: 20
                        clip: true; spacing: 8; model: notesModel; currentIndex: 0
                        delegate: Rectangle {
                            width: listView.width; height: 45; radius: 10
                            color: ListView.isCurrentItem ? overlay : "transparent"
                            property string noteTitle: model.title
                            property string noteBody: model.body

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                Rectangle { width: 3; height: 20; radius: 2; color: accent; visible: ListView.isCurrentItem }
                                Text {
                                    text: model.title; color: ListView.isCurrentItem ? textMain : textDim
                                    font.pixelSize: 14; font.bold: ListView.isCurrentItem; elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }
                            MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: listView.currentIndex = index; onClicked: root.openExistingNote(model.title, model.body) }
                        }
                    }
                }

                // --- STATUS BAR (LIST VIEW) ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    color: bgSidebar
                    radius: 20

                    // Patch for top corners
                    Rectangle { anchors.top: parent.top; width: parent.width; height: 20; color: parent.color }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Ctrl+N New | Ctrl+Q Quit | Ctrl+D Delete | Ctrl+R Reload"
                            color: "#50ffffff"
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // === VIEW 2: EDITOR ===
            ColumnLayout {
                spacing: 0

                // --- TOP CONTENT AREA ---
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 25
                    spacing: 10

                    TextField {
                        id: editorTitle
                        placeholderText: "Title"; placeholderTextColor: "#50ffffff"
                        text: "Note Title"; color: accent; font.pixelSize: 22; font.bold: true
                        background: null; Layout.fillWidth: true

                        onTextEdited: root.hasUnsavedChanges = true

                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Tab && (event.modifiers & Qt.ControlModifier)) {
                                editorBody.forceActiveFocus(); event.accepted = true
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: "#20ffffff" }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        TextArea {
                            id: editorBody
                            placeholderText: "Type your note here..."; color: textMain
                            font.pixelSize: 14; font.family: "Monospace"; wrapMode: Text.Wrap
                            selectionColor: accent; selectedTextColor: "#000000"
                            background: Rectangle { color: "transparent" }

                            onTextEdited: root.hasUnsavedChanges = true

                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Tab && (event.modifiers & Qt.ControlModifier)) {
                                    editorTitle.forceActiveFocus(); event.accepted = true
                                }
                            }
                        }
                    }
                }

                // --- STATUS BAR (EDITOR VIEW) ---
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    color: bgSidebar
                    radius: 20

                    // Patch for top corners
                    Rectangle { anchors.top: parent.top; width: parent.width; height: 20; color: parent.color }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 15; anchors.rightMargin: 15
                        spacing: 10

                        // 1. Status Icon
                        Rectangle {
                            width: 12; height: 12; radius: 6
                            color: {
                                if (root.isCreatingNew) return statusNew
                                if (root.hasUnsavedChanges) return statusUnsaved
                                return statusSaved
                            }
                        }

                        // 2. Status Text
                        Text {
                            text: {
                                if (root.isCreatingNew) return "New Note"
                                if (root.hasUnsavedChanges) return "Unsaved Changes"
                                return "Saved"
                            }
                            color: textDim; font.pixelSize: 12; font.bold: true
                        }

                        // 3. Spacer
                        Item { Layout.fillWidth: true }

                        // 4. Keyboard Shortcuts Hint
                        Text {
                            text: "Ctrl+S Save | Ctrl+Tab Focus | Esc Back"
                            color: "#50ffffff"
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }

        // === CONFIRMATION DIALOG ===
        Rectangle {
            id: confirmDialog
            visible: false; anchors.fill: parent; color: "#fa1e1e2e"; z: 999
            property string actionType: ""
            focus: visible

            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Y) confirmDialog.confirm()
                if (event.key === Qt.Key_N || event.key === Qt.Key_Escape) confirmDialog.close()
            }

            ColumnLayout {
                anchors.centerIn: parent; spacing: 15; width: parent.width - 40
                Text {
                    id: dialogText; text: "Are you sure?"; color: textMain
                    font.pixelSize: 18; font.bold: true; Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter; spacing: 20
                    Rectangle {
                        width: 60; height: 30; radius: 8; color: accent
                        Text { anchors.centerIn: parent; text: "Yes (Y)"; color: "#000000"; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: confirmDialog.confirm() }
                    }
                    Rectangle {
                        width: 60; height: 30; radius: 8; color: "#30ffffff"
                        Text { anchors.centerIn: parent; text: "No (N)"; color: textMain }
                        MouseArea { anchors.fill: parent; onClicked: confirmDialog.close() }
                    }
                }
            }

            function show(message, type) {
                dialogText.text = message; actionType = type; visible = true; forceActiveFocus()
            }
            function close() {
                visible = false
                if (viewStack.currentIndex === 0) searchBar.forceActiveFocus()
                else editorBody.forceActiveFocus()
            }
            function confirm() {
                if (actionType === "quit") Qt.quit()
                else if (actionType === "delete_list") { root.performDeleteList(); close() }
                else if (actionType === "delete_editor") { root.performDeleteEditor(); close() }
                else if (actionType === "discard") { root.closeEditor(); close() }
            }
        }
    } // End of Background Rectangle

    // --- LOGIC FUNCTIONS ---

    function startNewNote() {
        root.isCreatingNew = true; root.hasUnsavedChanges = false
        editorTitle.text = ""; editorBody.text = ""
        viewStack.currentIndex = 1; editorTitle.forceActiveFocus()
    }

    function openExistingNote(t, b) {
        root.isCreatingNew = false; root.hasUnsavedChanges = false
        editorTitle.text = t; editorBody.text = b
        viewStack.currentIndex = 1; editorBody.forceActiveFocus()
    }

    function saveCurrentNote() {
        if (editorTitle.text.trim() === "") return;
        if (root.isCreatingNew) {
            notesModel.addNote(editorTitle.text, editorBody.text)
            root.isCreatingNew = false
        } else {
            notesModel.updateNote(listView.currentIndex, editorTitle.text, editorBody.text)
        }
        root.hasUnsavedChanges = false
    }

    function performDeleteList() { notesModel.removeNote(listView.currentIndex) }

    function performDeleteEditor() {
        if (!root.isCreatingNew) notesModel.removeNote(listView.currentIndex)
        root.closeEditor()
    }

    function attemptCloseEditor() {
        if (!root.hasUnsavedChanges) { root.closeEditor(); return }
        if (appController.autoSave) { root.saveCurrentNote(); root.closeEditor() }
        else if (appController.silentMode) { root.closeEditor() }
        else { confirmDialog.show("Discard changes to '" + editorTitle.text + "'?", "discard") }
    }

    function closeEditor() {
        root.hasUnsavedChanges = false; viewStack.currentIndex = 0; searchBar.forceActiveFocus()
    }

} // End of Window
