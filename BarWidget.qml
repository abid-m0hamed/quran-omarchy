import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "QuranData.js" as QuranData

BarWidget {
  id: root
  moduleName: "io.github.abid-m0hamed.quran-omarchy"

  implicitWidth: barButton.implicitWidth
  implicitHeight: barButton.implicitHeight

  // --- Persistent State ---
  property string currentReciterId: ""
  property int currentSurahNum: 1
  property int savedPositionMs: 0
  property int pendingSeekMs: -1
  property string repeatMode: "none" // "none", "once", "multiple"
  property bool seekInProgress: false
  property double seekStartedAt: 0
  property int seekTargetMs: -1
  property int seekSettleTicks: 0
  property int seekStallTicks: 0
  property int seekSettlePositionMs: -1
  property bool shuffleEnabled: false
  property bool autoPlayNext: true
  property string saveLocation: Quickshell.env("HOME") + "/Music/Quran"
  property string draftSaveLocation: root.saveLocation
  property double totalListenedSeconds: 0
  property var surahSeconds: ({})
  property var reciterSeconds: ({})
  property var dailySeconds: ({}) // { "YYYY-MM-DD": seconds }
  property var favorites: [] // [{ reciterId: "...", surahNum: 1 }, ...]
  property var favoriteReciters: [] // ["reciterId", ...]
  property int hoveredDayIndex: -1

  // --- UI State ---
  property bool popupOpen: false
  property bool browseOpen: false
  property string browseTab: "surah" // "surah", "reciter", or "favorites"
  property string browseReciterId: ""
  property string searchSurah: ""
  property string searchReciter: ""
  property string searchFavorites: ""
  property string activePage: "player" // "player", "analytics", "settings"
  property bool downloadConfirmOpen: false
  property int pendingDownloadSurah: 1
  property string pendingDownloadReciterId: ""
  property string pendingDownloadSizeText: "Checking size..."
  property bool checkingDownloadSize: false
  property bool bulkDownloadConfirmOpen: false
  property string pendingBulkReciterId: ""
  property int pendingBulkTotal: 0
  property int pendingBulkDone: 0
  property bool isBulkDownloading: false
  property var bulkQueue: []
  property bool isDownloading: false
  property var dismissedPartialNotes: ({})

  // --- Bulk Download Control State ---
  property bool bulkCancelRequested: false
  property bool bulkRunningInBackground: false
  property int pendingBulkCurrentSurah: 0
  property var bulkFailures: []
  property bool checkingBulkSize: false
  property bool checkingBulkSpace: false
  property int bulkSizeRequestId: 0
  property var pendingBulkSizes: ({})
  property double pendingBulkExpectedBytes: 0
  property int pendingBulkUnknownSizes: 0
  property double pendingBulkAvailableBytes: 0
  property string pendingBulkError: ""
  property double bulkDownloadedBytes: 0
  readonly property double bulkMaxBatchBytes: 8 * 1024 * 1024 * 1024
  readonly property double bulkMinFreeBytes: 1 * 1024 * 1024 * 1024
  readonly property int bulkMaxFileBytes: 209715200

  // --- Delete Confirmation & Status Notification Modal State ---
  property bool deleteConfirmOpen: false
  property bool pendingDeleteIsBulk: false
  property string pendingDeleteReciterId: ""
  property int pendingDeleteSurahNum: 0

  property bool statusModalOpen: false
  property string statusModalTitle: ""
  property string statusModalMessage: ""

  // --- Installed Files & Performance Caches ---
  // Map of "reciterId/surahNum" -> true
  property var installedMap: ({})
  // Plugin-owned downloads, keyed by canonical library root + reciter + surah
  property var ownedDownloads: ({})
  // Canonical path of the current saveLocation (empty if missing/unavailable)
  property string canonicalSaveLocation: ""
  // Map of "reciterId" -> true
  property var reciterHasInstalled: ({})
  // Map of "reciterId" -> number of installed surahs (avoids O(114) scan per reciter row)
  property var reciterInstalledCount: ({})
  // Map of "reciterId" -> boolean (true when all available surahs are installed)
  property var reciterAllInstalled: ({})
  // Map of "reciterId/surahNum" -> formatted HTTP Content-Length string (avoids re-running curl -sIL)
  property var remoteSizeCache: ({})
  // Map of "reciterId/surahNum" -> true (O(1) favorite lookup instead of O(n) loop)
  property var favoritesMap: ({})
  // Cached Browse ListView model (rebuilt only when tab, search, reciter, favorites, or install map changes)
  property var browseListModel: []
  // Cached Analytics data (rebuilt only when Analytics page is open and stats change)
  property var cachedLast7Days: ({ days: [], maxSeconds: 0 })
  property var cachedTopSurahs: []
  property var cachedTopReciters: []
  property string cachedTodayKey: ""

  readonly property bool playerReady: !root.seekPending && player.duration > 0
  readonly property var currentReciter: QuranData.getReciter(root.currentReciterId)
  readonly property var browsedReciter: QuranData.getReciter(root.browseReciterId || root.currentReciterId)
  readonly property var currentSurah: QuranData.getSurah(root.currentSurahNum)
  readonly property bool isPlaying: player.playbackState === MediaPlayer.PlayingState
  readonly property bool isMediaFetching: player.mediaStatus === MediaPlayer.LoadingMedia
    || player.mediaStatus === MediaPlayer.BufferingMedia
    || player.mediaStatus === MediaPlayer.StalledMedia
  readonly property bool isSeekFetching: root.seekInProgress
  readonly property bool canStopPlayback: root.isPlaying
    || (root.seekInProgress && root.isMediaFetching)
  readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
  readonly property string stateFilePath: root.stateDir + "/omarchy/quran-audio-state.json"
  readonly property string libraryManifestPath: root.stateDir + "/omarchy/quran-audio-downloads.json"

  function close() {
    root.popupOpen = false
  }

  function clearSearchFocus() {
    if (searchField.activeFocus) searchField.focus = false
  }

  function showStatusModal(title, message) {
    root.statusModalTitle = title
    root.statusModalMessage = message
    root.statusModalOpen = true
  }

  function rebuildFavoritesMap() {
    var map = {}
    for (var i = 0; i < root.favorites.length; i++) {
      var f = root.favorites[i]
      if (f && f.reciterId && f.surahNum) {
        map[f.reciterId + "/" + Number(f.surahNum)] = true
      }
    }
    root.favoritesMap = map
  }

  function rebuildBrowseModel() {
    if (!root.popupOpen || !root.browseOpen) return
    var q = (root.browseTab === "surah"
      ? root.searchSurah
      : (root.browseTab === "reciter" ? root.searchReciter : root.searchFavorites)
    ).toLowerCase().trim()

    if (root.browseTab === "surah") {
      var res = []
      var browsed = root.browsedReciter
      for (var i = 0; i < QuranData.SURAHS.length; i++) {
        var s = QuranData.SURAHS[i]
        if (!QuranData.isSurahAvailable(browsed, s.number)) continue
        if (!q || s.name.toLowerCase().indexOf(q) !== -1 || String(s.number).indexOf(q) !== -1) {
          res.push(s)
        }
      }
      root.browseListModel = res
    } else if (root.browseTab === "reciter") {
      var favs = []
      var others = []
      for (var j = 0; j < QuranData.RECITERS.length; j++) {
        var r = QuranData.RECITERS[j]
        if (!q || r.name.toLowerCase().indexOf(q) !== -1) {
          if (root.isFavoriteReciter(r.id)) favs.push(r)
          else others.push(r)
        }
      }
      root.browseListModel = favs.concat(others)
    } else {
      var fRes = []
      for (var k = 0; k < root.favorites.length; k++) {
        var fav = root.favorites[k]
        if (!fav || !fav.reciterId || !fav.surahNum) continue
        var fSurah = QuranData.getSurah(Number(fav.surahNum))
        var fReciter = QuranData.getReciter(fav.reciterId)
        if (!q
            || fSurah.name.toLowerCase().indexOf(q) !== -1
            || String(fSurah.number).indexOf(q) !== -1
            || fReciter.name.toLowerCase().indexOf(q) !== -1) {
          fRes.push({
            reciterId: fav.reciterId,
            reciterName: fReciter.name,
            surahNum: fSurah.number,
            surahName: fSurah.name
          })
        }
      }
      root.browseListModel = fRes
    }
  }

  function refreshAnalyticsCache() {
    root.cachedLast7Days = root.last7DaysData()
    root.cachedTopSurahs = root.topEntries(root.surahSeconds, true)
    root.cachedTopReciters = root.topEntries(root.reciterSeconds, false)
  }

  onPopupOpenChanged: {
    if (root.popupOpen) {
      root.draftSaveLocation = root.saveLocation
      root.browseReciterId = root.currentReciterId
      resolveCanonicalSaveLocation()
      refreshInstalledFiles()
      rebuildBrowseModel()
    } else {
      root.clearSearchFocus()
    }
  }

  onSaveLocationChanged: {
    if (!saveLocationField.activeFocus) {
      root.draftSaveLocation = root.saveLocation
    }
  }

  onFavoritesChanged: {
    rebuildFavoritesMap()
    rebuildBrowseModel()
  }

  onFavoriteRecitersChanged: {
    if (root.browseTab === "reciter") rebuildBrowseModel()
  }

  onBrowseOpenChanged: rebuildBrowseModel()
  onBrowseTabChanged: rebuildBrowseModel()
  onBrowseReciterIdChanged: rebuildBrowseModel()
  onSearchSurahChanged: if (root.browseTab === "surah") rebuildBrowseModel()
  onSearchReciterChanged: if (root.browseTab === "reciter") rebuildBrowseModel()
  onSearchFavoritesChanged: if (root.browseTab === "favorites") rebuildBrowseModel()

  onActivePageChanged: {
    if (root.activePage === "analytics") {
      root.cachedTodayKey = root.dateKeyForOffset(0)
      root.refreshAnalyticsCache()
    }
  }

  Component.onCompleted: {
    root.cachedTodayKey = root.dateKeyForOffset(0)
    stateFile.reload()
    libraryManifestFile.reload()
    resolveCanonicalSaveLocation()
    refreshInstalledFiles()
  }

  // --- State Persistence ---
  FileView {
    id: stateFile
    path: root.stateFilePath
    onLoaded: {
      try {
        var raw = stateFile.text()
        if (!raw || raw.trim() === "") return
        var data = JSON.parse(raw)
        if (data.currentReciterId) {
          root.currentReciterId = QuranData.getReciter(String(data.currentReciterId)).id
          root.browseReciterId = root.currentReciterId
        }
        if (data.currentSurahNum >= 1 && data.currentSurahNum <= 114) root.currentSurahNum = Number(data.currentSurahNum)
        if (data.savedPositionMs >= 0) root.savedPositionMs = Number(data.savedPositionMs)
        if (data.repeatMode === "none" || data.repeatMode === "once" || data.repeatMode === "multiple") root.repeatMode = data.repeatMode
        if (typeof data.shuffleEnabled === "boolean") root.shuffleEnabled = data.shuffleEnabled
        if (typeof data.autoPlayNext === "boolean") root.autoPlayNext = data.autoPlayNext
        if (data.saveLocation) {
          root.saveLocation = String(data.saveLocation)
          root.draftSaveLocation = root.saveLocation
        }
        if (typeof data.totalListenedSeconds === "number") root.totalListenedSeconds = data.totalListenedSeconds
        if (data.surahSeconds && typeof data.surahSeconds === "object") root.surahSeconds = data.surahSeconds
        if (data.reciterSeconds && typeof data.reciterSeconds === "object") root.reciterSeconds = data.reciterSeconds
        if (data.dailySeconds && typeof data.dailySeconds === "object") root.dailySeconds = data.dailySeconds
        if (Array.isArray(data.favorites)) {
          root.favorites = data.favorites
          root.rebuildFavoritesMap()
        }
        if (Array.isArray(data.favoriteReciters)) root.favoriteReciters = data.favoriteReciters
        if (root.activePage === "analytics") root.refreshAnalyticsCache()
        root.rebuildBrowseModel()
        root.resolveCanonicalSaveLocation()
      } catch (e) {
        // Ignore corrupt state file
      }
    }
  }

  // --- Plugin Download Ownership Manifest ---
  FileView {
    id: libraryManifestFile
    path: root.libraryManifestPath
    onLoaded: {
      try {
        var raw = libraryManifestFile.text()
        var clean = {}
        if (raw && raw.trim() !== "") {
          var data = JSON.parse(raw)
          var files = (data && data.files && typeof data.files === "object") ? data.files : {}
          for (var k in files) {
            if (!Object.prototype.hasOwnProperty.call(files, k)) continue
            if (!root.isValidOwnedRecord(files[k])) continue
            var rec = files[k]
            clean[root.ownershipKey(rec.libraryRoot, rec.reciterId, rec.surahNum)] = {
              libraryRoot: String(rec.libraryRoot),
              reciterId: String(rec.reciterId),
              reciterName: String(rec.reciterName),
              surahNum: Number(rec.surahNum),
              relativePath: String(rec.relativePath),
              dev: String(rec.dev),
              ino: String(rec.ino),
              size: String(rec.size),
              mtime: String(rec.mtime)
            }
          }
        }
        root.ownedDownloads = clean
        root.rebuildBrowseModel()
      } catch (e) {
        root.ownedDownloads = ({})
      }
    }
  }

  function findExactReciter(reciterId) {
    if (!reciterId) return null
    for (var i = 0; i < QuranData.RECITERS.length; i++) {
      if (QuranData.RECITERS[i].id === reciterId) return QuranData.RECITERS[i]
    }
    return null
  }

  function ownershipKey(libraryRoot, reciterId, surahNum) {
    return JSON.stringify([String(libraryRoot), String(reciterId), Number(surahNum)])
  }

  function isValidOwnedRecord(rec) {
    if (!rec || typeof rec !== "object") return false
    if (typeof rec.libraryRoot !== "string" || rec.libraryRoot.charAt(0) !== "/" || rec.libraryRoot === "/") return false
    if (typeof rec.reciterId !== "string" || typeof rec.reciterName !== "string") return false
    var reciter = root.findExactReciter(rec.reciterId)
    if (!reciter || reciter.name !== rec.reciterName) return false
    var surahNum = Number(rec.surahNum)
    if (!(surahNum >= 1 && surahNum <= 114) || Math.floor(surahNum) !== surahNum) return false
    var expectedRelative = reciter.name + "/" + QuranData.padSurah(surahNum) + ".mp3"
    if (rec.relativePath !== expectedRelative) return false
    if (!/^\d+$/.test(String(rec.dev))) return false
    if (!/^\d+$/.test(String(rec.ino))) return false
    if (!/^\d+$/.test(String(rec.size))) return false
    if (!/^\d+$/.test(String(rec.mtime))) return false
    return true
  }

  function saveLibraryManifest() {
    libraryManifestFile.setText(JSON.stringify({ version: 1, files: root.ownedDownloads }, null, 2))
  }

  function ownedRecordForCurrentLibrary(reciterId, surahNum) {
    if (!root.canonicalSaveLocation) return null
    return root.ownedDownloads[root.ownershipKey(root.canonicalSaveLocation, reciterId, surahNum)] || null
  }

  function isSurahOwned(reciterId, surahNum) {
    return !!root.ownedRecordForCurrentLibrary(reciterId, surahNum)
  }

  function ownedRecordsForReciter(reciterId) {
    var out = []
    if (!root.canonicalSaveLocation) return out
    for (var k in root.ownedDownloads) {
      if (!Object.prototype.hasOwnProperty.call(root.ownedDownloads, k)) continue
      var rec = root.ownedDownloads[k]
      if (rec && rec.libraryRoot === root.canonicalSaveLocation && rec.reciterId === reciterId) {
        out.push(rec)
      }
    }
    return out
  }

  function hasOwnedForReciter(reciterId) {
    return root.ownedRecordsForReciter(reciterId).length > 0
  }

  function recordPublishedDownload(reciterId, surahNum, output) {
    var reciter = root.findExactReciter(reciterId)
    if (!reciter || !reciter.name) return null
    var lines = String(output || "").split("\n")
    var statLine = lines.length > 0 ? String(lines[0]).replace(/\r$/, "") : ""
    var libraryRoot = lines.length > 1 ? String(lines[1]).replace(/\r$/, "") : ""
    var m = statLine.match(/^(\d+) (\d+) (\d+) (\d+)$/)
    if (!m) return null
    if (!libraryRoot || libraryRoot.charAt(0) !== "/" || libraryRoot === "/") return null
    var record = {
      libraryRoot: libraryRoot,
      reciterId: reciter.id,
      reciterName: reciter.name,
      surahNum: Number(surahNum),
      relativePath: reciter.name + "/" + QuranData.padSurah(surahNum) + ".mp3",
      dev: m[1],
      ino: m[2],
      size: m[3],
      mtime: m[4]
    }
    if (!root.isValidOwnedRecord(record)) return null
    var next = Object.assign({}, root.ownedDownloads)
    next[root.ownershipKey(record.libraryRoot, record.reciterId, record.surahNum)] = record
    root.ownedDownloads = next
    root.saveLibraryManifest()
    return record
  }

  function removeOwnedRecords(records) {
    var next = Object.assign({}, root.ownedDownloads)
    var changed = false
    for (var i = 0; i < records.length; i++) {
      var rec = records[i]
      if (!rec) continue
      var key = root.ownershipKey(rec.libraryRoot, rec.reciterId, rec.surahNum)
      var current = next[key]
      if (current && current.dev === rec.dev && current.ino === rec.ino) {
        delete next[key]
        changed = true
      }
    }
    if (changed) {
      root.ownedDownloads = next
      root.saveLibraryManifest()
    }
  }

  function saveState() {
    var payload = {
      currentReciterId: root.currentReciterId,
      currentSurahNum: root.currentSurahNum,
      savedPositionMs: root.isPlaying ? player.position : root.savedPositionMs,
      repeatMode: root.repeatMode,
      shuffleEnabled: root.shuffleEnabled,
      autoPlayNext: root.autoPlayNext,
      saveLocation: root.saveLocation,
      totalListenedSeconds: Math.round(root.totalListenedSeconds),
      surahSeconds: root.surahSeconds,
      reciterSeconds: root.reciterSeconds,
      dailySeconds: root.dailySeconds,
      favorites: root.favorites,
      favoriteReciters: root.favoriteReciters
    }
    stateFile.setText(JSON.stringify(payload, null, 2))
  }

  function applySaveLocation() {
    var cleaned = String(root.draftSaveLocation || "").trim()
    if (!cleaned) cleaned = Quickshell.env("HOME") + "/Music/Quran"
    root.draftSaveLocation = cleaned
    if (cleaned === root.saveLocation) return
    root.saveLocation = cleaned
    // Reset caches immediately so missing/partial files in the new directory render as not downloaded
    root.installedMap = ({})
    root.reciterHasInstalled = ({})
    root.reciterInstalledCount = ({})
    root.reciterAllInstalled = ({})
    root.canonicalSaveLocation = ""
    root.rebuildBrowseModel()
    root.saveState()
    root.resolveCanonicalSaveLocation()
    root.refreshInstalledFiles()
  }

  function isFavorite(reciterId, surahNum) {
    if (!reciterId) return false
    return !!root.favoritesMap[reciterId + "/" + Number(surahNum)]
  }

  function toggleFavorite(reciterId, surahNum) {
    if (!reciterId) return
    var next = []
    var removed = false
    for (var i = 0; i < root.favorites.length; i++) {
      var f = root.favorites[i]
      if (!f) continue
      if (f.reciterId === reciterId && Number(f.surahNum) === Number(surahNum)) {
        removed = true
      } else {
        next.push(f)
      }
    }
    if (!removed) {
      next.push({ reciterId: reciterId, surahNum: Number(surahNum) })
    }
    root.favorites = next
    root.saveState()
  }

  function isFavoriteReciter(reciterId) {
    if (!reciterId) return false
    return root.favoriteReciters.indexOf(reciterId) !== -1
  }

  function toggleFavoriteReciter(reciterId) {
    if (!reciterId) return
    var next = root.favoriteReciters.slice()
    var idx = next.indexOf(reciterId)
    if (idx !== -1) {
      next.splice(idx, 1)
    } else {
      next.push(reciterId)
    }
    root.favoriteReciters = next
    root.saveState()
  }

  // --- Scan Local Installed Files ---
  Process {
    id: scanProcess
    command: ["find", root.saveLocation, "-maxdepth", "2", "-type", "f", "-name", "*.mp3"]
    stdout: StdioCollector {
      onStreamFinished: {
        var newInstalled = {}
        var newReciters = {}
        var newCounts = {}
        var lines = this.text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim()
          if (!line) continue
          var parts = line.split("/")
          if (parts.length < 2) continue
          var fileName = parts[parts.length - 1]
          var dirName = parts[parts.length - 2]
          var surahMatch = fileName.match(/^(\d{3})\.mp3$/)
          if (!surahMatch) continue
          var sNum = parseInt(surahMatch[1], 10)
          for (var r = 0; r < QuranData.RECITERS.length; r++) {
            if (QuranData.RECITERS[r].name === dirName) {
              var rId = QuranData.RECITERS[r].id
              var key = rId + "/" + sNum
              if (!newInstalled[key]) {
                newInstalled[key] = true
                newReciters[rId] = true
                newCounts[rId] = (newCounts[rId] || 0) + 1
              }
              break
            }
          }
        }
        var newAll = {}
        for (var j = 0; j < QuranData.RECITERS.length; j++) {
          var rec = QuranData.RECITERS[j]
          var expected = Array.isArray(rec.availableSurahs) ? rec.availableSurahs.length : 114
          newAll[rec.id] = expected > 0 && (newCounts[rec.id] || 0) >= expected
        }
        root.installedMap = newInstalled
        root.reciterHasInstalled = newReciters
        root.reciterInstalledCount = newCounts
        root.reciterAllInstalled = newAll
        root.rebuildBrowseModel()
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.installedMap = ({})
        root.reciterHasInstalled = ({})
        root.reciterInstalledCount = ({})
        root.reciterAllInstalled = ({})
        root.rebuildBrowseModel()
      }
    }
  }

  Process {
    id: reciterScanProcess
    property string reciterId: ""
    property string reciterName: ""
    property string scanLocation: ""
    property string pendingReciterId: ""
    onExited: function(exitCode) {
      if (!pendingReciterId) return
      var nextId = pendingReciterId
      pendingReciterId = ""
      root.startReciterScan(nextId)
    }
    stdout: StdioCollector {
      onStreamFinished: {
        var reciter = root.findExactReciter(reciterScanProcess.reciterId)
        if (!reciter || reciter.name !== reciterScanProcess.reciterName) return
        if (reciterScanProcess.scanLocation !== String(root.saveLocation)) return
        var found = {}
        var count = 0
        var lines = this.text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim()
          if (!line) continue
          var baseName = line.substring(line.lastIndexOf("/") + 1)
          var m = baseName.match(/^(\d{3})\.mp3$/)
          if (!m) continue
          var sNum = parseInt(m[1], 10)
          if (!found[sNum]) {
            found[sNum] = true
            count += 1
          }
        }
        var prefix = reciter.id + "/"
        var nextInstalled = Object.assign({}, root.installedMap)
        for (var key in nextInstalled) {
          if (Object.prototype.hasOwnProperty.call(nextInstalled, key) && key.indexOf(prefix) === 0) {
            delete nextInstalled[key]
          }
        }
        for (var surahStr in found) {
          if (Object.prototype.hasOwnProperty.call(found, surahStr)) {
            nextInstalled[prefix + surahStr] = true
          }
        }
        var nextHas = Object.assign({}, root.reciterHasInstalled)
        if (count > 0) nextHas[reciter.id] = true
        else delete nextHas[reciter.id]
        var nextCounts = Object.assign({}, root.reciterInstalledCount)
        nextCounts[reciter.id] = count
        var nextAll = Object.assign({}, root.reciterAllInstalled)
        var expected = Array.isArray(reciter.availableSurahs) ? reciter.availableSurahs.length : 114
        nextAll[reciter.id] = expected > 0 && count >= expected
        root.installedMap = nextInstalled
        root.reciterHasInstalled = nextHas
        root.reciterInstalledCount = nextCounts
        root.reciterAllInstalled = nextAll
      }
    }
  }

  function startReciterScan(reciterId) {
    var reciter = root.findExactReciter(reciterId)
    if (!reciter || !reciter.name) return
    reciterScanProcess.reciterId = reciter.id
    reciterScanProcess.reciterName = reciter.name
    reciterScanProcess.scanLocation = String(root.saveLocation)
    reciterScanProcess.command = [
      "find", root.localReciterDirPath(reciter.name),
      "-maxdepth", "1", "-type", "f", "-name", "*.mp3"
    ]
    reciterScanProcess.running = true
  }

  function refreshInstalledByReciter(reciterId) {
    var reciter = root.findExactReciter(reciterId)
    if (!reciter || !reciter.name) return
    if (reciterScanProcess.running) {
      reciterScanProcess.pendingReciterId = reciter.id
      return
    }
    root.startReciterScan(reciter.id)
  }

  function refreshInstalledFiles() {
    if (!scanProcess.running) {
      scanProcess.command = ["find", root.saveLocation, "-maxdepth", "2", "-type", "f", "-name", "*.mp3"]
      scanProcess.running = true
    }
  }

  function isSurahInstalled(reciterId, surahNum) {
    return !!root.installedMap[reciterId + "/" + surahNum]
  }

  function areAllSurahsInstalled(reciterId) {
    return !!root.reciterAllInstalled[reciterId]
  }

  function localFilePath(reciterName, surahNum) {
    var cleanDir = String(root.saveLocation).replace(/\/+$/, "")
    return cleanDir + "/" + reciterName + "/" + QuranData.padSurah(surahNum) + ".mp3"
  }

  function localReciterDirPath(reciterName) {
    var cleanDir = String(root.saveLocation).replace(/\/+$/, "")
    return cleanDir + "/" + reciterName
  }

  // --- Canonical Library Root Resolution ---
  Process {
    id: canonicalRootProcess
    property string requestedBase: ""
    stdout: StdioCollector {
      id: canonicalRootStdout
      onStreamFinished: {
        if (canonicalRootProcess.requestedBase !== String(root.saveLocation)) return
        var value = String(this.text || "").trim()
        if (value && value.charAt(0) === "/" && value !== "/") {
          root.canonicalSaveLocation = value
        } else {
          root.canonicalSaveLocation = ""
        }
      }
    }
  }

  function resolveCanonicalSaveLocation() {
    if (canonicalRootProcess.running) canonicalRootProcess.running = false
    var base = String(root.saveLocation)
    canonicalRootProcess.requestedBase = base
    var script = 'base=$1; if [ -e "$base" ]; then r=$(realpath -e -- "$base" 2>/dev/null) || exit 0; if [ -d "$r" ] && [ "$r" != "/" ]; then printf "%s\\n" "$r"; fi; fi'
    canonicalRootProcess.command = ["sh", "-c", script, "_", base]
    canonicalRootProcess.running = true
  }

  // --- Validated Transfer and Deletion Helpers ---
  function buildDownloadCommand(baseLocation, reciterName, surahNum, url) {
    var fileName = QuranData.padSurah(surahNum) + ".mp3"
    var script = [
      'set -eu',
      'umask 077',
      'base=$1; reciter=$2; file=$3; url=$4',
      'case "$reciter" in ""|"."|".."|*/*) exit 10 ;; esac',
      'stage=""',
      'tmp=""',
      'cleanup() {',
      '  if [ -n "$tmp" ] && { [ -e "$tmp" ] || [ -L "$tmp" ]; }; then rm -f -- "$tmp" 2>/dev/null || true; fi',
      '  if [ -n "$stage" ]; then rmdir -- "$stage" 2>/dev/null || true; fi',
      '}',
      'trap cleanup EXIT HUP INT TERM',
      'mkdir -p -- "$base"',
      'base_real=$(realpath -e -- "$base")',
      'test -d "$base_real"',
      'test "$base_real" != "/"',
      "avail_kb=$(df -Pk -- \"$base_real\" | awk 'NR==2 {print $4}') || exit 74",
      'test -n "$avail_kb" || exit 74',
      'min_free_kb=1048576',
      'max_file_kb=204800',
      'test "$avail_kb" -ge $((min_free_kb + max_file_kb)) || exit 73',
      'stage=$(mktemp -d -- "$base_real/.quran-part.XXXXXXXXXX")',
      'chmod 700 -- "$stage"',
      'tmp=$(mktemp -- "$stage/part.XXXXXXXXXX")',
      'chmod 600 -- "$tmp"',
      'curl -fsSL --max-time 600 --max-filesize 209715200 -o "$tmp" --url "$url"',
      'test -f "$tmp"',
      'test ! -L "$tmp"',
      'tmp_real=$(realpath -e -- "$tmp")',
      'test "$(dirname -- "$tmp_real")" = "$stage"',
      'destdir="$base_real/$reciter"',
      'if [ -e "$destdir" ] || [ -L "$destdir" ]; then',
      '  test -d "$destdir"',
      '  test ! -L "$destdir"',
      'else',
      '  mkdir -- "$destdir"',
      'fi',
      'destdir_real=$(realpath -e -- "$destdir")',
      'test "$destdir_real" = "$destdir"',
      'test -d "$destdir_real"',
      'test ! -L "$destdir"',
      'dest="$destdir_real/$file"',
      'if [ -e "$dest" ] || [ -L "$dest" ]; then exit 20; fi',
      'ln -T -- "$tmp" "$dest"',
      'rm -f -- "$tmp"',
      'tmp=""',
      'rmdir -- "$stage" 2>/dev/null || true',
      'stage=""',
      'stat -c "%d %i %s %Y" -- "$dest"',
      'printf "%s\\n" "$base_real"'
    ].join("\n")
    return ["sh", "-c", script, "_", String(baseLocation), String(reciterName), fileName, String(url)]
  }

  function processFailureDetail(exitCode, stderrText) {
    var raw = String(stderrText || "").trim()
    var detail = ""
    if (raw !== "") {
      var lines = raw.split(/\r?\n/)
      for (var i = lines.length - 1; i >= 0; i--) {
        var line = lines[i].trim()
        if (line !== "") {
          detail = line
          break
        }
      }
    }
    if (detail === "") {
      if (exitCode === 10) detail = "Invalid reciter name."
      else if (exitCode === 20) detail = "Destination file already exists."
      else if (exitCode === 22) detail = "HTTP request failed (curl exit 22)."
      else if (exitCode === 28) detail = "Download timed out (curl exit 28)."
      else if (exitCode === 63) detail = "File exceeds maximum allowed size (curl exit 63)."
      else if (exitCode === 73) detail = "Not enough free disk space (at least 1 GB must remain free)."
      else if (exitCode === 74) detail = "Could not determine free disk space."
      else detail = "Process exited with code " + exitCode + "."
    }
    if (detail.length > 200) detail = detail.slice(0, 197) + "..."
    return "Exit " + exitCode + ": " + detail
  }

  function buildDeleteCommand(libraryRoot, reciterName, records) {
    var script = [
      'set -eu',
      'root=$1',
      'reciter=$2',
      'shift 2',
      'case "$reciter" in ""|"."|".."|*/*) exit 10 ;; esac',
      'test "$#" -ge 5',
      'root_real=$(realpath -e -- "$root")',
      'test "$root_real" = "$root"',
      'test -d "$root_real"',
      'test "$root_real" != "/"',
      'destdir="$root_real/$reciter"',
      'if [ -L "$destdir" ]; then exit 30; fi',
      'if [ ! -e "$destdir" ]; then',
      '  skipped=$(($# / 5))',
      '  printf "done\\t%s\\t%s\\n" "0" "$skipped"',
      '  exit 0',
      'fi',
      'test -d "$destdir"',
      'destdir_real=$(realpath -e -- "$destdir")',
      'test "$destdir_real" = "$destdir"',
      'removed=0',
      'skipped=0',
      'while [ "$#" -gt 0 ]; do',
      '  rel=$1; dev=$2; ino=$3; size=$4; mtime=$5; shift 5',
      '  case "$rel" in',
      '    "$reciter"/[0-9][0-9][0-9].mp3) ;;',
      '    *) skipped=$((skipped + 1)); continue ;;',
      '  esac',
      '  file=${rel#"$reciter"/}',
      '  dest="$destdir_real/$file"',
      '  if [ -L "$dest" ] || [ ! -e "$dest" ] || [ ! -f "$dest" ]; then',
      '    skipped=$((skipped + 1)); continue',
      '  fi',
      '  dest_real=$(realpath -e -- "$dest" 2>/dev/null) || { skipped=$((skipped + 1)); continue; }',
      '  if [ "$dest_real" != "$dest" ]; then skipped=$((skipped + 1)); continue; fi',
      '  cur=$(stat -c "%d %i %s %Y" -- "$dest" 2>/dev/null) || { skipped=$((skipped + 1)); continue; }',
      '  if [ "$cur" != "$dev $ino $size $mtime" ]; then skipped=$((skipped + 1)); continue; fi',
      '  rm -f -- "$dest"',
      '  removed=$((removed + 1))',
      '  printf "removed\\t%s\\n" "$rel"',
      'done',
      'if [ ! -L "$destdir" ] && [ -d "$destdir" ]; then rmdir -- "$destdir" 2>/dev/null || true; fi',
      'printf "done\\t%s\\t%s\\n" "$removed" "$skipped"'
    ].join("\n")
    var args = ["sh", "-c", script, "_", String(libraryRoot), String(reciterName)]
    for (var i = 0; i < records.length; i++) {
      args.push(String(records[i].relativePath), String(records[i].dev), String(records[i].ino), String(records[i].size), String(records[i].mtime))
    }
    return args
  }

  // --- Delete Plugin-Owned Files Only ---
  Process {
    id: deleteProcess
    property string reciterId: ""
    property int surahNum: 0
    property bool isBulk: false
    property var records: []
    stdout: StdioCollector {
      id: deleteStdout
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var reciter = root.findExactReciter(deleteProcess.reciterId)
      if (exitCode === 0) {
        var removed = []
        var skipped = 0
        var lines = String(deleteStdout.text || "").split("\n")
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].replace(/\r$/, "")
          if (line.indexOf("removed\t") === 0) {
            removed.push(line.substring(8))
          } else if (line.indexOf("done\t") === 0) {
            var parts = line.split("\t")
            skipped = parseInt(parts[2], 10) || 0
          }
        }
        root.removeOwnedRecords(deleteProcess.records)
        if (reciter) {
          var currentRel = reciter.name + "/" + QuranData.padSurah(root.currentSurahNum) + ".mp3"
          if (root.currentReciterId === reciter.id && removed.indexOf(currentRel) !== -1) {
            if (root.isPlaying) {
              player.stop()
              root.savedPositionMs = 0
            }
          }
          if (deleteProcess.isBulk) {
            if (removed.length === 0 && skipped > 0) {
              root.showStatusModal("Delete Skipped", "No plugin-recorded files matched for " + reciter.name + ".")
            } else {
              root.showStatusModal("Deleted", "Deleted " + removed.length + " downloaded surah(s) for " + reciter.name + "."
                + (skipped > 0 ? " Skipped " + skipped + " changed or missing file(s)." : ""))
            }
          } else {
            var surah = QuranData.getSurah(deleteProcess.surahNum)
            if (removed.length > 0) {
              root.showStatusModal("Deleted", "Deleted Surah " + surah.name + " - " + reciter.name + ".")
            } else {
              root.showStatusModal("Delete Skipped", "The recorded file was changed or missing.")
            }
          }
        }
        root.refreshInstalledFiles()
      } else {
        root.showStatusModal("Delete Failed", "Refusing to delete unverified files.")
      }
    }
  }

  function requestDeleteSurah(reciterId, surahNum) {
    var reciter = root.findExactReciter(reciterId || root.currentReciterId)
    if (!reciter || !reciter.name) return
    if (!root.ownedRecordForCurrentLibrary(reciter.id, surahNum)) {
      root.showStatusModal("Delete Unavailable", "This file is not recorded as downloaded by this plugin.")
      return
    }
    root.pendingDeleteIsBulk = false
    root.pendingDeleteReciterId = reciter.id
    root.pendingDeleteSurahNum = surahNum
    root.deleteConfirmOpen = true
  }

  function requestDeleteReciter(reciterId) {
    var reciter = root.findExactReciter(reciterId)
    if (!reciter || !reciter.name) return
    if (!root.hasOwnedForReciter(reciter.id)) {
      root.showStatusModal("Delete Unavailable", "No files for this reciter are recorded as downloaded by this plugin.")
      return
    }
    root.pendingDeleteIsBulk = true
    root.pendingDeleteReciterId = reciter.id
    root.pendingDeleteSurahNum = 0
    root.deleteConfirmOpen = true
  }

  function confirmDelete() {
    var reciter = root.findExactReciter(root.pendingDeleteReciterId)
    root.deleteConfirmOpen = false
    if (!reciter || !reciter.name) return
    if (deleteProcess.running) deleteProcess.running = false
    if (!root.canonicalSaveLocation) {
      root.showStatusModal("Delete Failed", "The download library location is unavailable.")
      return
    }

    var records = []
    if (root.pendingDeleteIsBulk) {
      records = root.ownedRecordsForReciter(reciter.id)
    } else {
      var rec = root.ownedRecordForCurrentLibrary(reciter.id, root.pendingDeleteSurahNum)
      if (rec) records.push(rec)
    }
    if (records.length === 0) {
      root.showStatusModal("Delete Failed", "No plugin-recorded download was found for this selection.")
      return
    }

    deleteProcess.reciterId = reciter.id
    deleteProcess.surahNum = root.pendingDeleteSurahNum
    deleteProcess.isBulk = root.pendingDeleteIsBulk
    deleteProcess.records = records
    deleteProcess.command = root.buildDeleteCommand(root.canonicalSaveLocation, reciter.name, records)
    deleteProcess.running = true
  }

  // --- Audio Device Tracking & Playback (No Overlapping) ---
  MediaDevices {
    id: mediaDevices
    onDefaultAudioOutputChanged: {
      var nextDevice = mediaDevices.defaultAudioOutput
      if (!nextDevice) return
      audioOutput.device = nextDevice
      if (root.isPlaying) {
        var resumeMs = player.position
        var currentSrc = player.source
        player.stop()
        root.pendingSeekMs = resumeMs > 0 ? resumeMs : -1
        root.seekPending = resumeMs > 0
        root.seekTargetMs = resumeMs > 0 ? resumeMs : -1
        root.seekSettleTicks = 0
        root.seekStallTicks = 0
        root.seekSettlePositionMs = -1
        root.seekInProgress = resumeMs > 0
        root.seekStartedAt = resumeMs > 0 ? Date.now() : 0
        player.source = ""
        player.source = currentSrc
        player.play()
      }
    }
  }

  AudioOutput {
    id: audioOutput
    volume: 1.0
    device: mediaDevices.defaultAudioOutput
  }

  MediaPlayer {
    id: player
    audioOutput: audioOutput
    onPlaybackStateChanged: {
      if (player.playbackState === MediaPlayer.StoppedState) {
        if (root.seekInProgress) root.clearSeekState()
        root.saveState()
      }
    }
    onErrorOccurred: {
      root.clearSeekState()
    }
    onMediaStatusChanged: {
      if ((player.mediaStatus === MediaPlayer.LoadedMedia || player.mediaStatus === MediaPlayer.BufferedMedia)
          && root.pendingSeekMs >= 0) {
        const target = root.pendingSeekMs
        root.pendingSeekMs = -1
        root.seekPending = false
        if (target > 0) {
          root.seekTargetMs = target
          root.seekSettleTicks = 0
          root.seekStallTicks = 0
          root.seekSettlePositionMs = -1
          root.seekInProgress = true
          root.seekStartedAt = Date.now()
          player.position = target
        } else {
          root.seekTargetMs = -1
          root.seekStallTicks = 0
          root.seekInProgress = false
          root.seekStartedAt = 0
        }
      }
      if (player.mediaStatus === MediaPlayer.InvalidMedia) {
        root.clearSeekState()
      }
      if (player.mediaStatus === MediaPlayer.EndOfMedia && !endOfMediaTimer.running) {
        endOfMediaTimer.start()
      }
    }
  }

  Timer {
    id: endOfMediaTimer
    interval: 0
    repeat: false
    onTriggered: root.handleEndOfMedia()
  }

  function clearSeekState() {
    root.pendingSeekMs = -1
    root.seekPending = false
    root.seekTargetMs = -1
    root.seekSettleTicks = 0
    root.seekStallTicks = 0
    root.seekSettlePositionMs = -1
    root.seekStartedAt = 0
    root.seekInProgress = false
  }

  Timer {
    id: seekSettleTimer
    interval: 250
    repeat: true
    running: root.seekInProgress
    onTriggered: {
      // Bounded timeout so a stuck fetch or non-advancing stream can never
      // leave seek state (and Stop/Play controls) locked indefinitely.
      if (root.seekStartedAt > 0 && Date.now() - root.seekStartedAt >= 15000) {
        root.clearSeekState()
        return
      }
      if (root.isMediaFetching) {
        root.seekSettleTicks = 0
        root.seekStallTicks = 0
        root.seekSettlePositionMs = -1
        return
      }
      if (player.playbackState !== MediaPlayer.PlayingState) {
        root.seekStallTicks += 1
        if (root.seekStallTicks >= 4) {
          root.clearSeekState()
        }
        return
      }
      root.seekStallTicks = 0
      if (root.seekSettlePositionMs < 0) {
        root.seekSettlePositionMs = player.position
        return
      }
      if (player.position === root.seekSettlePositionMs) return
      root.seekSettlePositionMs = player.position
      root.seekSettleTicks += 1
      if (root.seekSettleTicks >= 2) {
        root.clearSeekState()
      }
    }
  }

  // Analytics & periodic position saver (runs ONLY while playing)
  Timer {
    id: playTimer
    interval: 1000
    repeat: true
    running: root.isPlaying
    onTriggered: {
      root.totalListenedSeconds += 1
      var sKey = String(root.currentSurahNum)
      var rKey = root.currentReciterId
      root.surahSeconds[sKey] = (root.surahSeconds[sKey] || 0) + 1
      root.reciterSeconds[rKey] = (root.reciterSeconds[rKey] || 0) + 1

      if (!root.cachedTodayKey) root.cachedTodayKey = root.dateKeyForOffset(0)
      var dKey = root.cachedTodayKey
      root.dailySeconds[dKey] = (root.dailySeconds[dKey] || 0) + 1

      root.savedPositionMs = player.position
      if (root.activePage === "analytics") {
        root.refreshAnalyticsCache()
      }
      if (Math.round(root.totalListenedSeconds) % 10 === 0) {
        root.cachedTodayKey = root.dateKeyForOffset(0)
        root.saveState()
      }
    }
  }

  property bool seekPending: false

  function playSurah(surahNum, reciterId, resumePosMs) {
    // Stop any currently playing audio first to prevent overlapping
    player.stop()
    if (reciterId) {
      root.currentReciterId = QuranData.getReciter(reciterId).id
      root.browseReciterId = root.currentReciterId
    }
    if (surahNum >= 1 && surahNum <= 114) root.currentSurahNum = surahNum

    // Always bind to the latest system default output device before playing
    if (mediaDevices.defaultAudioOutput) {
      audioOutput.device = mediaDevices.defaultAudioOutput
    }

    var reciter = QuranData.getReciter(root.currentReciterId)
    if (!reciter || !reciter.specifier) return
    var installed = root.isSurahInstalled(reciter.id, root.currentSurahNum)
    var src = installed
      ? ("file://" + root.localFilePath(reciter.name, root.currentSurahNum))
      : QuranData.buildAudioUrl(QuranData.DEFAULT_BASE_URL, reciter.specifier, root.currentSurahNum, reciter)

    root.pendingSeekMs = (resumePosMs && resumePosMs > 0) ? resumePosMs : -1
    root.seekPending = root.pendingSeekMs > 0
    root.seekTargetMs = root.pendingSeekMs > 0 ? root.pendingSeekMs : -1
    root.seekSettleTicks = 0
    root.seekStallTicks = 0
    root.seekSettlePositionMs = -1
    root.seekInProgress = root.seekPending
    root.seekStartedAt = root.seekPending ? Date.now() : 0
    player.source = src
    player.play()
    root.saveState()
  }

  function handleEndOfMedia() {
    if (root.repeatMode === "once") {
      root.repeatMode = "none"
      root.savedPositionMs = 0
      player.stop()
      root.saveState()
      root.replayCurrentSurah()
    } else if (root.repeatMode === "multiple") {
      root.replayCurrentSurah()
    } else if (root.autoPlayNext) {
      root.pickNextSurah(true)
    } else {
      root.savedPositionMs = 0
      root.clearSeekState()
      root.saveState()
    }
  }

  function replayCurrentSurah() {
    root.savedPositionMs = 0
    player.stop()
    player.source = ""
    root.playSurah(root.currentSurahNum, root.currentReciterId, 0)
  }

  function togglePlayStop() {
    if (root.canStopPlayback) {
      // Stop remains available during a seek/fetch; cancel the pending seek.
      var stopPos = (root.seekInProgress && root.seekTargetMs >= 0)
        ? root.seekTargetMs
        : player.position
      root.clearSeekState()
      root.savedPositionMs = stopPos
      player.stop()
      root.saveState()
    } else {
      if (root.isSeekFetching) return
      root.playSurah(root.currentSurahNum, root.currentReciterId, root.savedPositionMs)
    }
  }

  function seekToMs(targetMs) {
    var clamped = Math.max(0, Math.round(targetMs))
    root.seekTargetMs = clamped
    root.seekSettleTicks = 0
    root.seekStallTicks = 0
    root.seekSettlePositionMs = -1
    root.seekInProgress = true
    root.seekStartedAt = Date.now()
    player.position = clamped
  }

  function seekByMs(deltaMs) {
    // While a seek is still settling, player.position may not reflect the
    // requested target yet; accumulate from the pending target so repeated
    // +/-15s presses add up instead of overwriting each other.
    var baseMs = root.isPlaying
      ? ((root.seekInProgress && root.seekTargetMs >= 0) ? root.seekTargetMs : player.position)
      : root.savedPositionMs
    var maxMs = player.duration > 0 ? player.duration : Math.max(0, baseMs + deltaMs)
    var targetMs = Math.max(0, Math.min(maxMs, Math.round(baseMs + deltaMs)))
    root.savedPositionMs = targetMs
    if (root.isPlaying && player.duration > 0) {
      root.seekToMs(targetMs)
    }
    root.saveState()
  }

  function nextSurah(autoPlay) {
    var reciter = root.currentReciter
    var next = root.currentSurahNum
    for (var i = 0; i < 114; i++) {
      next = next >= 114 ? 1 : next + 1
      if (QuranData.isSurahAvailable(reciter, next)) break
    }
    root.savedPositionMs = 0
    if (autoPlay || root.isPlaying) {
      root.playSurah(next, root.currentReciterId, 0)
    } else {
      root.currentSurahNum = next
      root.saveState()
    }
  }

  function prevSurah() {
    var reciter = root.currentReciter
    var prev = root.currentSurahNum
    for (var i = 0; i < 114; i++) {
      prev = prev <= 1 ? 114 : prev - 1
      if (QuranData.isSurahAvailable(reciter, prev)) break
    }
    root.savedPositionMs = 0
    if (root.isPlaying) {
      root.playSurah(prev, root.currentReciterId, 0)
    } else {
      root.currentSurahNum = prev
      root.saveState()
    }
  }

  function toggleShuffle() {
    root.shuffleEnabled = !root.shuffleEnabled
    root.saveState()
  }

  function pickNextSurah(autoPlay) {
    if (root.shuffleEnabled) {
      var reciter = root.currentReciter
      var candidates = []
      var fallback = []
      for (var s = 1; s <= 114; s++) {
        if (QuranData.isSurahAvailable(reciter, s)) {
          fallback.push(s)
          if (s !== root.currentSurahNum) candidates.push(s)
        }
      }
      var pool = candidates.length > 0 ? candidates : fallback
      if (pool.length === 0) return
      var picked = pool[Math.floor(Math.random() * pool.length)]
      root.savedPositionMs = 0
      if (autoPlay || root.isPlaying) {
        root.playSurah(picked, root.currentReciterId, 0)
      } else {
        root.currentSurahNum = picked
        root.saveState()
      }
    } else {
      root.nextSurah(autoPlay)
    }
  }

  function cycleRepeat() {
    if (root.repeatMode === "none") root.repeatMode = "once"
    else if (root.repeatMode === "once") root.repeatMode = "multiple"
    else root.repeatMode = "none"
    root.saveState()
  }

  // --- HTTP HEAD File Size Check ---
  Process {
    id: headProcess
    stdout: StdioCollector {
      onStreamFinished: {
        root.checkingDownloadSize = false
        var lines = this.text.split("\n")
        var contentLength = 0
        for (var i = 0; i < lines.length; i++) {
          var m = lines[i].match(/^content-length:\s*(\d+)/i)
          if (m) contentLength = parseInt(m[1], 10)
        }
        var sizeStr = contentLength > 0 ? QuranData.formatBytes(contentLength) : "Unknown size"
        root.pendingDownloadSizeText = sizeStr
        if (contentLength > 0) {
          var cacheKey = (root.pendingDownloadReciterId || root.currentReciterId) + "/" + root.pendingDownloadSurah
          var nextCache = Object.assign({}, root.remoteSizeCache)
          nextCache[cacheKey] = sizeStr
          root.remoteSizeCache = nextCache
        }
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0 && root.checkingDownloadSize) {
        root.checkingDownloadSize = false
        root.pendingDownloadSizeText = "Unknown size"
      }
    }
  }

  // --- Download Process (single surah, staged and published atomically) ---
  Process {
    id: downloadProcess
    property string reciterId: ""
    property int surahNum: 0
    property string baseLocation: ""
    stdout: StdioCollector {
      id: downloadStdout
      waitForEnd: true
    }
    stderr: StdioCollector {
      id: downloadStderr
      waitForEnd: true
    }
    onExited: function(exitCode) {
      root.isDownloading = false
      var reciter = root.findExactReciter(downloadProcess.reciterId)
      if (!reciter) {
        root.showStatusModal("Download Failed",
          "Failed to download the selected surah.\n" + root.processFailureDetail(exitCode, downloadStderr.text))
        return
      }
      if (exitCode === 0) {
        var rec = root.recordPublishedDownload(reciter.id, downloadProcess.surahNum, downloadStdout.text)
        if (rec) {
          if (downloadProcess.baseLocation === String(root.saveLocation)) {
            root.canonicalSaveLocation = rec.libraryRoot
          }
          root.showStatusModal("Downloaded",
            "Downloaded Surah " + QuranData.getSurah(downloadProcess.surahNum).name + " - " + reciter.name + ".")
          root.refreshInstalledByReciter(reciter.id)
          return
        }
      }
      var reason = exitCode === 0
        ? "Downloaded file could not be verified."
        : root.processFailureDetail(exitCode, downloadStderr.text)
      root.showStatusModal("Download Failed",
        "Failed to download Surah " + QuranData.getSurah(downloadProcess.surahNum).name
        + " - " + reciter.name + ".\n" + reason)
    }
  }

  function requestDownload(surahNum, reciterId) {
    var reciter = root.findExactReciter(reciterId || root.currentReciterId)
    if (!reciter || !reciter.specifier) return
    var cacheKey = reciter.id + "/" + surahNum
    root.pendingDownloadReciterId = reciter.id
    root.pendingDownloadSurah = surahNum
    if (root.remoteSizeCache[cacheKey]) {
      root.pendingDownloadSizeText = root.remoteSizeCache[cacheKey]
      root.checkingDownloadSize = false
      root.downloadConfirmOpen = true
      return
    }
    var url = QuranData.buildAudioUrl(QuranData.DEFAULT_BASE_URL, reciter.specifier, surahNum, reciter)
    root.pendingDownloadSizeText = "Checking size..."
    root.checkingDownloadSize = true
    root.downloadConfirmOpen = true

    if (headProcess.running) headProcess.running = false
    headProcess.command = ["curl", "-sIL", "--max-time", "8", url]
    headProcess.running = true
  }

  function startDownload() {
    if (downloadProcess.running) return
    var reciter = root.findExactReciter(root.pendingDownloadReciterId || root.currentReciterId)
    if (!reciter || !reciter.specifier) return
    var surahNum = root.pendingDownloadSurah
    var url = QuranData.buildAudioUrl(QuranData.DEFAULT_BASE_URL, reciter.specifier, surahNum, reciter)
    var base = String(root.saveLocation)
    downloadProcess.reciterId = reciter.id
    downloadProcess.surahNum = surahNum
    downloadProcess.baseLocation = base
    root.downloadConfirmOpen = false
    root.isDownloading = true
    root.showStatusModal("Downloading",
      "Downloading Surah " + QuranData.getSurah(surahNum).name + " - " + reciter.name + "...")
    downloadProcess.command = root.buildDownloadCommand(base, reciter.name, surahNum, url)
    downloadProcess.running = true
  }

  // --- Bulk Size and Free-Space Checks ---
  Process {
    id: bulkSizeProcess
    property int requestId: 0
    property string reciterId: ""
    property var surahs: []
    property var urlSurahs: ({})
    property int pendingRequestId: 0
    property string pendingReciterId: ""
    property var pendingSurahs: []
    property var pendingUrlSurahs: ({})
    property var pendingCommand: []
    stdout: StdioCollector {
      id: bulkSizeStdout
      waitForEnd: true
    }
    stderr: StdioCollector {
      id: bulkSizeStderr
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var currentId = bulkSizeProcess.requestId
      if (currentId === root.bulkSizeRequestId && root.bulkDownloadConfirmOpen) {
        var sizes = {}
        var known = 0
        var unknown = 0
        var lines = bulkSizeStdout.text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim()
          if (!line) continue
          var m = line.match(/^(\d+)\s+(\d*)\s+(\S+)$/)
          if (!m) continue
          var surah = bulkSizeProcess.urlSurahs[m[3]]
          if (surah === undefined) continue
          var code = parseInt(m[1], 10)
          var length = m[2] ? parseInt(m[2], 10) : 0
          sizes[surah] = (code >= 200 && code < 300 && length > 0) ? length : 0
        }
        for (var j = 0; j < bulkSizeProcess.surahs.length; j++) {
          var s = bulkSizeProcess.surahs[j]
          if (sizes[s] === undefined) sizes[s] = 0
          if (sizes[s] > 0) known += sizes[s]
          else unknown += 1
        }
        root.pendingBulkSizes = sizes
        root.pendingBulkUnknownSizes = unknown
        root.pendingBulkExpectedBytes = known + unknown * root.bulkMaxFileBytes
        root.checkingBulkSize = false
        if (root.pendingBulkExpectedBytes > root.bulkMaxBatchBytes) {
          root.pendingBulkError = "Batch size " + QuranData.formatBytes(root.pendingBulkExpectedBytes)
            + " exceeds the " + QuranData.formatBytes(root.bulkMaxBatchBytes) + " batch limit"
            + (unknown > 0 ? " (some file sizes could not be determined)." : ".")
        } else {
          root.startBulkSpaceCheck(bulkSizeProcess.reciterId)
        }
      }
      if (bulkSizeProcess.pendingRequestId !== 0) {
        var pr = bulkSizeProcess.pendingRequestId
        var prec = bulkSizeProcess.pendingReciterId
        var psu = bulkSizeProcess.pendingSurahs
        var purl = bulkSizeProcess.pendingUrlSurahs
        var pcmd = bulkSizeProcess.pendingCommand
        bulkSizeProcess.pendingRequestId = 0
        bulkSizeProcess.pendingReciterId = ""
        bulkSizeProcess.pendingSurahs = []
        bulkSizeProcess.pendingUrlSurahs = ({})
        bulkSizeProcess.pendingCommand = []
        root.launchBulkSizeRequest(pr, prec, psu, purl, pcmd)
      }
    }
  }

  Process {
    id: bulkSpaceProcess
    property int requestId: 0
    stdout: StdioCollector {
      id: bulkSpaceStdout
      waitForEnd: true
    }
    onExited: function(exitCode) {
      if (bulkSpaceProcess.requestId !== root.bulkSizeRequestId) return
      if (!root.bulkDownloadConfirmOpen) return
      root.checkingBulkSpace = false
      if (exitCode !== 0) {
        root.pendingBulkError = "Could not determine free disk space."
        return
      }
      var kb = parseInt(String(bulkSpaceStdout.text || "").trim(), 10)
      if (!(kb >= 0)) {
        root.pendingBulkError = "Could not determine free disk space."
        return
      }
      root.pendingBulkAvailableBytes = kb * 1024
      var required = root.pendingBulkExpectedBytes + root.bulkMinFreeBytes
      if (root.pendingBulkAvailableBytes < required) {
        root.pendingBulkError = "Not enough free disk space: "
          + QuranData.formatBytes(root.pendingBulkAvailableBytes) + " available, "
          + QuranData.formatBytes(required) + " needed (includes "
          + QuranData.formatBytes(root.bulkMinFreeBytes) + " reserve)."
      }
    }
  }

  function launchBulkSizeRequest(requestId, reciterId, surahs, urlSurahs, cmd) {
    bulkSizeProcess.requestId = requestId
    bulkSizeProcess.reciterId = reciterId
    bulkSizeProcess.surahs = surahs
    bulkSizeProcess.urlSurahs = urlSurahs
    bulkSizeProcess.command = cmd
    bulkSizeProcess.running = true
  }

  function startBulkSpaceCheck(reciterId) {
    root.checkingBulkSpace = true
    root.pendingBulkAvailableBytes = 0
    root.pendingBulkError = ""
    if (bulkSpaceProcess.running) bulkSpaceProcess.running = false
    bulkSpaceProcess.requestId = root.bulkSizeRequestId
    var script = [
      'p=$1',
      'while [ ! -d "$p" ] && [ "$p" != "/" ]; do p=$(dirname -- "$p"); done',
      "df -Pk -- \"$p\" | awk 'NR==2 {print $4}'"
    ].join("\n")
    bulkSpaceProcess.command = ["sh", "-c", script, "_", String(root.saveLocation)]
    bulkSpaceProcess.running = true
  }

  function closeBulkDownloadConfirm() {
    root.bulkDownloadConfirmOpen = false
    root.bulkSizeRequestId += 1
    root.checkingBulkSize = false
    root.checkingBulkSpace = false
    if (bulkSizeProcess.running) bulkSizeProcess.running = false
    if (bulkSpaceProcess.running) bulkSpaceProcess.running = false
    bulkSizeProcess.pendingRequestId = 0
    bulkSizeProcess.pendingReciterId = ""
    bulkSizeProcess.pendingSurahs = []
    bulkSizeProcess.pendingUrlSurahs = ({})
    bulkSizeProcess.pendingCommand = []
  }

  // --- Bulk Download All Surahs for a Reciter ---
  Process {
    id: bulkDownloadProcess
    property string reciterId: ""
    property int surahNum: 0
    property string baseLocation: ""
    stdout: StdioCollector {
      id: bulkDownloadStdout
      waitForEnd: true
    }
    stderr: StdioCollector {
      id: bulkDownloadStderr
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var reciter = root.findExactReciter(bulkDownloadProcess.reciterId)
      var rec = null
      var failure = ""
      if (exitCode === 0 && reciter) {
        rec = root.recordPublishedDownload(reciter.id, bulkDownloadProcess.surahNum, bulkDownloadStdout.text)
        if (rec && bulkDownloadProcess.baseLocation === String(root.saveLocation)) {
          root.canonicalSaveLocation = rec.libraryRoot
        }
        if (!rec) failure = "Exit 0: Downloaded file could not be verified."
      } else {
        failure = root.processFailureDetail(exitCode, bulkDownloadStderr.text)
      }
      if (root.bulkCancelRequested) {
        root.isBulkDownloading = false
        root.bulkCancelRequested = false
        root.bulkRunningInBackground = false
        root.bulkQueue = []
        root.showStatusModal("Download Cancelled",
          "Stopped bulk download for " + (reciter ? reciter.name : "reciter") + ".")
        if (rec) {
          root.pendingBulkDone += 1
          root.refreshInstalledByReciter(reciter.id)
        }
        return
      }
      if (exitCode === 73 || exitCode === 74) {
        root.isBulkDownloading = false
        root.bulkRunningInBackground = false
        root.bulkQueue = []
        root.showStatusModal("Download Stopped",
          "Stopped bulk download for " + (reciter ? reciter.name : "reciter") + ": "
          + (exitCode === 73
              ? ("not enough free disk space (at least "
                 + QuranData.formatBytes(root.bulkMinFreeBytes) + " must remain free).")
              : "could not determine free disk space."))
        return
      }
      root.pendingBulkDone += 1
      if (!rec) {
        var failures = root.bulkFailures.slice()
        failures.push({ surahNum: bulkDownloadProcess.surahNum, reason: failure })
        root.bulkFailures = failures
      } else {
        root.bulkDownloadedBytes += Number(rec.size || 0)
        root.refreshInstalledByReciter(reciter.id)
      }
      root.downloadNextInBulkQueue()
    }
  }

  function requestBulkDownload(reciterId) {
    var reciter = root.findExactReciter(reciterId)
    if (!reciter || !reciter.specifier) return
    var missing = []
    for (var s = 1; s <= 114; s++) {
      if (!QuranData.isSurahAvailable(reciter, s)) continue
      if (!root.isSurahInstalled(reciter.id, s)) missing.push(s)
    }
    if (missing.length === 0) {
      root.showStatusModal("Already Downloaded", "All surahs are already downloaded for " + reciter.name + ".")
      return
    }
    root.pendingBulkReciterId = reciter.id
    root.pendingBulkTotal = missing.length
    root.pendingBulkDone = 0
    root.bulkQueue = missing
    root.bulkFailures = []
    root.checkingBulkSize = true
    root.checkingBulkSpace = false
    root.pendingBulkSizes = ({})
    root.pendingBulkExpectedBytes = 0
    root.pendingBulkUnknownSizes = 0
    root.pendingBulkAvailableBytes = 0
    root.pendingBulkError = ""
    root.bulkSizeRequestId += 1
    var requestId = root.bulkSizeRequestId
    var urlToSurah = {}
    var cmd = ["curl", "--parallel", "--parallel-max", "8", "-s", "-I", "-L", "--max-time", "8",
      "-w", "%{http_code} %header{content-length} %{url_effective}\n"]
    for (var ui = 0; ui < missing.length; ui++) {
      var uSurah = missing[ui]
      var uUrl = QuranData.buildAudioUrl(QuranData.DEFAULT_BASE_URL, reciter.specifier, uSurah, reciter)
      urlToSurah[uUrl] = uSurah
      cmd.push("-o", "/dev/null", uUrl)
    }
    root.bulkDownloadConfirmOpen = true
    if (bulkSizeProcess.running) {
      bulkSizeProcess.pendingRequestId = requestId
      bulkSizeProcess.pendingReciterId = reciter.id
      bulkSizeProcess.pendingSurahs = missing
      bulkSizeProcess.pendingUrlSurahs = urlToSurah
      bulkSizeProcess.pendingCommand = cmd
    } else {
      root.launchBulkSizeRequest(requestId, reciter.id, missing, urlToSurah, cmd)
    }
  }

  function startBulkDownload() {
    if (root.checkingBulkSize || root.checkingBulkSpace || root.pendingBulkError !== "") return
    root.bulkDownloadConfirmOpen = false
    root.isBulkDownloading = true
    root.bulkCancelRequested = false
    root.bulkRunningInBackground = false
    root.bulkFailures = []
    root.bulkDownloadedBytes = 0
    root.downloadNextInBulkQueue()
  }

  function cancelBulkDownload() {
    root.bulkCancelRequested = true
    if (bulkDownloadProcess.running) bulkDownloadProcess.running = false
  }

  function downloadNextInBulkQueue() {
    if (root.bulkCancelRequested) {
      root.isBulkDownloading = false
      root.bulkCancelRequested = false
      root.bulkRunningInBackground = false
      root.bulkQueue = []
      var cr = root.findExactReciter(root.pendingBulkReciterId)
      root.showStatusModal("Download Cancelled", "Stopped bulk download for " + (cr ? cr.name : "reciter") + ".")
      root.refreshInstalledByReciter(root.pendingBulkReciterId)
      return
    }
    if (root.bulkDownloadedBytes > root.bulkMaxBatchBytes) {
      var overReciter = root.findExactReciter(root.pendingBulkReciterId)
      root.bulkQueue = []
      root.showStatusModal("Download Stopped",
        "Stopped bulk download for " + (overReciter ? overReciter.name : "reciter")
        + ": downloaded size exceeded the "
        + QuranData.formatBytes(root.bulkMaxBatchBytes) + " batch limit.")
      root.isBulkDownloading = false
      root.bulkRunningInBackground = false
      return
    }
    if (!root.bulkQueue || root.bulkQueue.length === 0) {
      root.isBulkDownloading = false
      root.bulkRunningInBackground = false
      var r = root.findExactReciter(root.pendingBulkReciterId)
      var rName = r ? r.name : "reciter"
      if (root.bulkFailures.length > 0) {
        var errorLines = []
        var shown = Math.min(root.bulkFailures.length, 8)
        for (var fi = 0; fi < shown; fi++) {
          var fail = root.bulkFailures[fi]
          errorLines.push("- " + QuranData.getSurah(fail.surahNum).name + ": " + fail.reason)
        }
        if (root.bulkFailures.length > shown) {
          errorLines.push("... and " + (root.bulkFailures.length - shown) + " more")
        }
        root.showStatusModal("Download Finished with Errors",
          "Finished " + rName + " with " + root.bulkFailures.length
          + " failed surah(s):\n" + errorLines.join("\n"))
      } else {
        root.showStatusModal("Download Complete", "Finished downloading " + rName + ".")
      }
      root.refreshInstalledByReciter(root.pendingBulkReciterId)
      return
    }
    if (bulkDownloadProcess.running) return
    var nextSurah = root.bulkQueue.shift()
    var nextReserve = Number(root.pendingBulkSizes[nextSurah] || 0)
    if (!(nextReserve > 0)) nextReserve = root.bulkMaxFileBytes
    if (root.bulkDownloadedBytes + nextReserve > root.bulkMaxBatchBytes) {
      var limitReciter = root.findExactReciter(root.pendingBulkReciterId)
      root.bulkQueue = []
      root.isBulkDownloading = false
      root.bulkRunningInBackground = false
      root.showStatusModal("Download Stopped",
        "Stopped bulk download for " + (limitReciter ? limitReciter.name : "reciter")
        + ": next file would exceed the "
        + QuranData.formatBytes(root.bulkMaxBatchBytes) + " batch limit.")
      return
    }
    root.pendingBulkCurrentSurah = nextSurah
    var reciter = root.findExactReciter(root.pendingBulkReciterId)
    if (!reciter || !reciter.specifier) {
      root.downloadNextInBulkQueue()
      return
    }
    var url = QuranData.buildAudioUrl(QuranData.DEFAULT_BASE_URL, reciter.specifier, nextSurah, reciter)
    var base = String(root.saveLocation)
    if (!root.bulkRunningInBackground) {
      root.showStatusModal("Downloading",
        "Downloading " + reciter.name + " (" + (QuranData.NO_OF_SURAHS - root.pendingBulkTotal +root.pendingBulkDone + 1) + "/" + QuranData.NO_OF_SURAHS + ")...")
    }
    bulkDownloadProcess.reciterId = reciter.id
    bulkDownloadProcess.surahNum = nextSurah
    bulkDownloadProcess.baseLocation = base
    bulkDownloadProcess.command = root.buildDownloadCommand(base, reciter.name, nextSurah, url)
    bulkDownloadProcess.running = true
  }

  // --- Helpers ---
  function dateKeyForOffset(daysAgo) {
    var d = new Date()
    d.setHours(12, 0, 0, 0)
    d.setDate(d.getDate() - (daysAgo || 0))
    var y = d.getFullYear()
    var m = d.getMonth() + 1
    var day = d.getDate()
    return y + "-" + (m < 10 ? "0" : "") + m + "-" + (day < 10 ? "0" : "") + day
  }

  function last7DaysData() {
    var names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    var result = []
    var maxSec = 0
    for (var i = 6; i >= 0; i--) {
      var d = new Date()
      d.setHours(12, 0, 0, 0)
      d.setDate(d.getDate() - i)
      var key = root.dateKeyForOffset(i)
      var secs = Number(root.dailySeconds[key] || 0)
      if (secs > maxSec) maxSec = secs
      result.push({
        key: key,
        day: i === 0 ? "Today" : names[d.getDay()],
        shortDay: names[d.getDay()],
        seconds: secs
      })
    }
    return { days: result, maxSeconds: maxSec }
  }

  function formatTime(ms) {
    var totalSec = Math.floor((ms || 0) / 1000)
    var m = Math.floor(totalSec / 60)
    var s = totalSec % 60
    return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
  }

  function topEntries(mapObj, isSurah) {
    var combined = {}
    for (var k in mapObj) {
      if (!mapObj.hasOwnProperty(k)) continue
      var secs = Number(mapObj[k] || 0)
      if (secs <= 0) continue
      var normalizedKey = isSurah ? String(parseInt(k, 10)) : QuranData.getReciter(k).id
      var label = isSurah ? QuranData.getSurah(parseInt(normalizedKey, 10)).name : QuranData.getReciter(normalizedKey).name
      if (!combined[normalizedKey]) {
        combined[normalizedKey] = { key: normalizedKey, label: label, seconds: 0 }
      }
      combined[normalizedKey].seconds += secs
    }
    var arr = []
    for (var ck in combined) {
      if (combined.hasOwnProperty(ck)) arr.push(combined[ck])
    }
    arr.sort(function(a, b) { return b.seconds - a.seconds })
    return arr.slice(0, 5)
  }

  // --- Bar Button with Detailed Outline Sketch of Quran + Bookmark ---
  WidgetButton {
    id: barButton
    anchors.fill: parent
    bar: root.bar
    text: ""
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? root.barSize : Style.bar.iconSlot
    fixedHeight: root.vertical ? Style.bar.iconSlot : root.barSize
    active: root.isPlaying
    tooltipText: root.isBulkDownloading
      ? ("Downloading " + QuranData.getReciter(root.pendingBulkReciterId).name
         + " (" + QuranData.NO_OF_SURAHS - root.pendingBulkTotal + root.pendingBulkDone + "/" + QuranData.NO_OF_SURAHS + ")")
      : (root.currentSurah.name + " — " + root.currentReciter.name)
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.togglePlayStop()
      } else if (root.isBulkDownloading && root.bulkRunningInBackground) {
        // Bring the bulk progress modal back into view
        root.bulkRunningInBackground = false
      } else {
        root.popupOpen = !root.popupOpen
      }
    }

    Canvas {
      id: barIconCanvas
      anchors.centerIn: parent
      width: Style.space(20)
      height: Style.space(20)
      antialiasing: true
      scale: barButton.pressScale

      property color strokeColor: root.isPlaying
        ? (root.bar ? root.bar.urgent : Commons.Color.urgent)
        : (root.bar ? root.bar.barForeground : Commons.Color.foreground)
      onStrokeColorChanged: requestPaint()

      onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          ctx.strokeStyle = strokeColor
          ctx.lineWidth = Math.max(1.3, Math.min(width, height) * 0.052)
          ctx.lineCap = "round"
          ctx.lineJoin = "round"

          var w = width
          var h = height

          var leftEdge = w * 0.21
          var spineX = w * 0.305
          var rightEdge = w * 0.79
          var topEdge = h * 0.20
          var bottomCover = h * 0.78
          var backEdge = h * 0.83

          var bmLeft = w * 0.45
          var bmRight = w * 0.62
          var bmMid = (bmLeft + bmRight) * 0.5
          var bmTipY = h * 0.905
          var bmNotchY = h * 0.865

          ctx.beginPath()
          ctx.moveTo(w * 0.26, topEdge)
          ctx.lineTo(w * 0.74, topEdge)
          ctx.quadraticCurveTo(rightEdge, topEdge, rightEdge, h * 0.27)
          ctx.lineTo(rightEdge, h * 0.73)
          ctx.quadraticCurveTo(rightEdge, bottomCover, w * 0.72, bottomCover)
          ctx.lineTo(bmRight, bottomCover)

          ctx.moveTo(bmLeft, bottomCover)
          ctx.lineTo(w * 0.26, bottomCover)
          ctx.quadraticCurveTo(leftEdge, bottomCover, leftEdge, h * 0.73)
          ctx.lineTo(leftEdge, h * 0.27)
          ctx.quadraticCurveTo(leftEdge, topEdge, w * 0.26, topEdge)
          ctx.stroke()

          ctx.beginPath()
          ctx.moveTo(leftEdge + w * 0.012, h * 0.805)
          ctx.lineTo(bmLeft, backEdge)
          ctx.moveTo(bmRight, backEdge)
          ctx.lineTo(rightEdge - w * 0.012, h * 0.805)
          ctx.stroke()

          ctx.beginPath()
          ctx.moveTo(spineX, topEdge)
          ctx.lineTo(spineX, bottomCover)
          ctx.stroke()

          ctx.beginPath()
          ctx.moveTo(bmLeft, bottomCover)
          ctx.lineTo(bmLeft, bmTipY)
          ctx.lineTo(bmMid, bmNotchY)
          ctx.lineTo(bmRight, bmTipY)
          ctx.lineTo(bmRight, bottomCover)
          ctx.closePath()
          ctx.stroke()

          var cx = w * 0.545
          var cy = h * 0.49
          var r = Math.min(w, h) * 0.115

          ctx.strokeRect(cx - r, cy - r, r * 2, r * 2)

          ctx.save()
          ctx.translate(cx, cy)
          ctx.rotate(Math.PI / 4)
          ctx.strokeRect(-r, -r, r * 2, r * 2)
          ctx.restore()

          ctx.beginPath()
          ctx.arc(cx, cy, Math.min(w, h) * 0.019, 0, Math.PI * 2)
          ctx.fillStyle = strokeColor
          ctx.fill()
      }
    }
  }

  // --- Popup Panel (KeyboardPanel grants Wayland keyboard focus for TextField) ---
  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(mainCol.implicitHeight)

    ColumnLayout {
      id: mainCol
      width: parent.width
      spacing: Style.space(8)
      focus: root.popupOpen && !searchField.activeFocus && !saveLocationField.activeFocus

      Keys.onPressed: function(event) {
        if (searchField.activeFocus || saveLocationField.activeFocus) return
        if (root.downloadConfirmOpen || root.bulkDownloadConfirmOpen || root.deleteConfirmOpen || root.statusModalOpen) {
          if (event.key === Qt.Key_Escape) {
            if (headProcess.running) headProcess.running = false
            root.checkingDownloadSize = false
            root.downloadConfirmOpen = false
            root.bulkDownloadConfirmOpen = false
            root.deleteConfirmOpen = false
            root.statusModalOpen = false
            event.accepted = true
          }
          return
        }
        if (event.key === Qt.Key_Space) {
          root.togglePlayStop()
          event.accepted = true
        } else if (event.key === Qt.Key_Left) {
          root.seekByMs(-15000)
          event.accepted = true
        } else if (event.key === Qt.Key_Right) {
          root.seekByMs(15000)
          event.accepted = true
        } else if (event.key === Qt.Key_P) {
          root.prevSurah()
          event.accepted = true
        } else if (event.key === Qt.Key_N) {
          root.nextSurah(false)
          event.accepted = true
        } else if (event.key === Qt.Key_R) {
          root.cycleRepeat()
          event.accepted = true
        } else if (event.key === Qt.Key_B) {
          root.activePage = "player"
          root.browseOpen = !root.browseOpen
          event.accepted = true
        } else if (event.key === Qt.Key_F) {
          root.toggleFavorite(root.currentReciterId, root.currentSurahNum)
          event.accepted = true
        } else if (event.key === Qt.Key_A) {
          root.activePage = (root.activePage === "analytics" ? "player" : "analytics")
          event.accepted = true
        } else if (event.key === Qt.Key_S) {
          root.activePage = (root.activePage === "settings" ? "player" : "settings")
          event.accepted = true
        } else if (event.key === Qt.Key_Slash) {
          root.activePage = "player"
          root.browseOpen = true
          searchField.forceActiveFocus()
          event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
          if (root.activePage !== "player") root.activePage = "player"
          else root.close()
          event.accepted = true
        }
      }

      // Top bar: Back button on Analytics/Settings, or Logo + Title/Reciter + Page Toggles on Player
      RowLayout {
        Layout.fillWidth: true
        visible: root.activePage !== "player"
        spacing: Style.space(8)

        Button {
          text: "󰁍 Back"
          onClicked: {
            root.clearSearchFocus()
            root.activePage = "player"
          }
        }

        Item { Layout.fillWidth: true }
      }

      RowLayout {
        Layout.fillWidth: true
        visible: root.activePage === "player"
        spacing: Style.space(10)

        // Logo: Opened Quran on Quran Stand (Rehal)
        Canvas {
          id: logoCanvas
          Layout.preferredWidth: Style.space(40)
          Layout.preferredHeight: Style.space(36)
          antialiasing: true
          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.strokeStyle = Commons.Color.popups.text
            ctx.lineWidth = 1.5
            ctx.lineCap = "round"
            ctx.lineJoin = "round"

            var w = width
            var h = height

            ctx.beginPath()
            ctx.moveTo(w * 0.20, h * 0.90)
            ctx.lineTo(w * 0.72, h * 0.56)
            ctx.moveTo(w * 0.80, h * 0.90)
            ctx.lineTo(w * 0.28, h * 0.56)
            ctx.stroke()

            ctx.beginPath()
            ctx.moveTo(w * 0.50, h * 0.56)
            ctx.quadraticCurveTo(w * 0.30, h * 0.54, w * 0.14, h * 0.36)
            ctx.lineTo(w * 0.20, h * 0.18)
            ctx.quadraticCurveTo(w * 0.36, h * 0.30, w * 0.50, h * 0.34)
            ctx.closePath()
            ctx.stroke()

            ctx.beginPath()
            ctx.moveTo(w * 0.50, h * 0.56)
            ctx.quadraticCurveTo(w * 0.70, h * 0.54, w * 0.86, h * 0.36)
            ctx.lineTo(w * 0.80, h * 0.18)
            ctx.quadraticCurveTo(w * 0.64, h * 0.30, w * 0.50, h * 0.34)
            ctx.closePath()
            ctx.stroke()
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.space(2)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.currentSurah.number + ". " + root.currentSurah.name
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.currentReciter.name
            color: Commons.Color.popups.text
            opacity: 0.65
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }

        // Analytics button
        Button {
          text: "󰄨"
          onClicked: {
            root.clearSearchFocus()
            root.activePage = "analytics"
          }
        }

        // Settings button
        Button {
          text: "󰒓"
          onClicked: {
            root.clearSearchFocus()
            root.activePage = "settings"
          }
        }
      }

      // === PLAYER PAGE ===
      ColumnLayout {
        Layout.fillWidth: true
        visible: root.activePage === "player"
        spacing: Style.space(8)

        // Progress / Time
        RowLayout {
          Layout.fillWidth: true
          Text {
            textFormat: Text.PlainText
            text: root.formatTime(seekSlider.pressed ? seekSlider.value : (root.isPlaying && root.playerReady ? player.position : root.savedPositionMs))
            color: Commons.Color.popups.text
            opacity: 0.65
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
          Item { Layout.fillWidth: true }
          Text {
            textFormat: Text.PlainText
            text: player.duration > 0 ? root.formatTime(player.duration) : "--:--"
            color: Commons.Color.popups.text
            opacity: 0.65
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }

        // Media Seeking Slider
        Slider {
          id: seekSlider
          Layout.fillWidth: true
          implicitHeight: Style.space(18)
          enabled: player.duration > 0
          // Keep keyboard focus on the panel so Left/Right always seek +/-15s
          // even after the slider has been dragged with the mouse.
          focusPolicy: Qt.NoFocus
          from: 0
          to: player.duration > 0 ? player.duration : 1
          value: seekSlider.pressed ? seekSlider.value : (root.isPlaying && root.playerReady ? player.position : Math.min(root.savedPositionMs, to))

          onMoved: {
            if (root.isPlaying) {
              root.seekToMs(Math.round(value))
            } else {
              root.savedPositionMs = Math.round(value)
            }
          }

          onPressedChanged: {
            if (pressed) root.clearSearchFocus()
            if (!pressed && player.duration > 0) {
              var targetMs = Math.round(value)
              root.savedPositionMs = targetMs
              if (root.isPlaying) {
                root.seekToMs(targetMs)
              }
              root.saveState()
            }
          }

          background: Rectangle {
            x: seekSlider.leftPadding
            y: seekSlider.topPadding + seekSlider.availableHeight / 2 - height / 2
            width: seekSlider.availableWidth
            height: Style.space(4)
            radius: height / 2
            color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.2)

            Rectangle {
              width: seekSlider.visualPosition * parent.width
              height: parent.height
              radius: height / 2
              color: Commons.Color.popups.text
            }
          }

          handle: Rectangle {
            x: seekSlider.leftPadding + seekSlider.visualPosition * (seekSlider.availableWidth - width)
            y: seekSlider.topPadding + seekSlider.availableHeight / 2 - height / 2
            width: Style.space(12)
            height: Style.space(12)
            radius: width / 2
            color: Commons.Color.popups.text
            opacity: seekSlider.enabled ? (seekSlider.pressed ? 1.0 : 0.9) : 0.4
          }

          HoverHandler {
            cursorShape: seekSlider.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          }
        }

        // Media Controls: Shuffle toggle, Prev, Play/Stop, Next, Repeat
        RowLayout {
          id: mediaControls
          Layout.alignment: Qt.AlignHCenter
          spacing: Style.space(10)

          readonly property real buttonScale: 1.1
          readonly property int buttonFontSize: Math.round(Style.font.body * buttonScale)
          readonly property int buttonPaddingX: Math.round(Style.spacing.controlPaddingX * buttonScale)
          readonly property int buttonPaddingY: Math.round(Style.spacing.controlPaddingY * buttonScale)

          Button {
            text: "󰒟"
            fontSize: mediaControls.buttonFontSize
            horizontalPadding: mediaControls.buttonPaddingX
            verticalPadding: mediaControls.buttonPaddingY
            opacity: root.shuffleEnabled ? 1.0 : 0.45
            onClicked: {
              root.clearSearchFocus()
              root.toggleShuffle()
            }
          }

          Button {
            text: "󰒮"
            fontSize: mediaControls.buttonFontSize
            horizontalPadding: mediaControls.buttonPaddingX
            verticalPadding: mediaControls.buttonPaddingY
            onClicked: {
              root.clearSearchFocus()
              root.prevSurah()
            }
          }

          Button {
            id: playPauseButton
            text: root.canStopPlayback ? "󰓛" : "󰐊"
            fontSize: mediaControls.buttonFontSize
            horizontalPadding: mediaControls.buttonPaddingX
            verticalPadding: mediaControls.buttonPaddingY
            foreground: Commons.Color.popups.background
            background: Commons.Color.popups.text
            color: {
              var bg = Commons.Color.popups.text
              if (!playPauseButton.hot) return bg
              var fg = Commons.Color.popups.background
              var a = 0.16
              return Qt.rgba(bg.r * (1 - a) + fg.r * a,
                             bg.g * (1 - a) + fg.g * a,
                             bg.b * (1 - a) + fg.b * a, 1)
            }
            enabled: !root.isSeekFetching || root.canStopPlayback
            onClicked: {
              root.clearSearchFocus()
              root.togglePlayStop()
            }
          }

          Button {
            text: "󰒭"
            fontSize: mediaControls.buttonFontSize
            horizontalPadding: mediaControls.buttonPaddingX
            verticalPadding: mediaControls.buttonPaddingY
            onClicked: {
              root.clearSearchFocus()
              root.nextSurah(false)
            }
          }

          Button {
            text: root.repeatMode === "once" ? "󰑘" : (root.repeatMode === "multiple" ? "󰑖" : "󰑗")
            fontSize: mediaControls.buttonFontSize
            horizontalPadding: mediaControls.buttonPaddingX
            verticalPadding: mediaControls.buttonPaddingY
            opacity: root.repeatMode === "none" ? 0.5 : 1.0
            onClicked: {
              root.clearSearchFocus()
              root.cycleRepeat()
            }
          }
        }

        // External Links: Read & Tafsir (50/50 full width)
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          Button {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconText: "󰭣"
            text: "Read ↗"
            onClicked: {
              root.clearSearchFocus()
              Qt.openUrlExternally("https://quran.com/" + root.currentSurah.number)
            }
          }

          Button {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconText: "󱆀"
            text: "Tafsir ↗"
            onClicked: {
              root.clearSearchFocus()
              Qt.openUrlExternally("https://quran.com/" + root.currentSurah.number + "/1/tafsirs/en-tafisr-ibn-kathir")
            }
          }
        }

        // Borderless "Browse" / "Collapse" toggle with underline on hover & larger arrow icon
        RowLayout {
          Layout.alignment: Qt.AlignHCenter
          spacing: Style.space(4)

          Text {
            textFormat: Text.PlainText
            text: root.browseOpen ? "Collapse" : "Browse"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.underline: browseToggleMouse.containsMouse
          }

          Text {
            textFormat: Text.PlainText
            text: root.browseOpen ? "▴" : "▾"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body + 6
          }

          MouseArea {
            id: browseToggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.clearSearchFocus()
              root.browseOpen = !root.browseOpen
            }
          }
        }

        // === BROWSE SECTION ===
        ColumnLayout {
          Layout.fillWidth: true
          visible: root.browseOpen
          spacing: Style.space(6)

          // Three tabs: Surah | Reciter | Favorites
          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(4)

            Button {
              Layout.fillWidth: true
              text: "Surah"
              opacity: root.browseTab === "surah" ? 1.0 : 0.65
              onClicked: {
                root.clearSearchFocus()
                root.browseTab = "surah"
              }
            }

            Button {
              Layout.fillWidth: true
              text: "Reciter"
              opacity: root.browseTab === "reciter" ? 1.0 : 0.65
              onClicked: {
                root.clearSearchFocus()
                root.browseTab = "reciter"
              }
            }

            Button {
              Layout.fillWidth: true
              text: "Favorites"
              opacity: root.browseTab === "favorites" ? 1.0 : 0.65
              onClicked: {
                root.clearSearchFocus()
                root.browseTab = "favorites"
              }
            }
          }

          // Search Box (state maintained per tab)
          TextField {
            id: searchField
            Layout.fillWidth: true
            implicitWidth: 0
            placeholderText: root.browseTab === "surah"
              ? "Search surah..."
              : (root.browseTab === "reciter" ? "Search reciter..." : "Search favorites...")
            text: root.browseTab === "surah"
              ? root.searchSurah
              : (root.browseTab === "reciter" ? root.searchReciter : root.searchFavorites)
            onTextEdited: {
              if (root.browseTab === "surah") root.searchSurah = text
              else if (root.browseTab === "reciter") root.searchReciter = text
              else root.searchFavorites = text
            }
            Keys.onEscapePressed: function(event) {
              searchField.focus = false
              event.accepted = true
            }
          }

          // Closable note when browsed reciter does not have all 114 surahs
          Rectangle {
            Layout.fillWidth: true
            readonly property bool isPartial: root.browsedReciter
              && Array.isArray(root.browsedReciter.availableSurahs)
              && root.browsedReciter.availableSurahs.length < 114
            readonly property bool isDismissed: !!root.dismissedPartialNotes[root.browsedReciter.id]
            visible: root.browseTab === "surah" && isPartial && !isDismissed
            radius: Style.cornerRadius
            color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08)
            border.width: 1
            border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.2)
            implicitHeight: partialNoteRow.implicitHeight + Style.space(8)

            RowLayout {
              id: partialNoteRow
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              anchors.rightMargin: Style.space(6)
              spacing: Style.space(6)

              Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: "Note: " + (root.browsedReciter.availableSurahs ? root.browsedReciter.availableSurahs.length : 0) + "/114 surahs available for " + root.browsedReciter.name + "."
                color: Commons.Color.popups.text
                opacity: 0.8
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
              }

              Text {
                textFormat: Text.PlainText
                text: "✕"
                color: Commons.Color.popups.text
                opacity: 0.65
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                MouseArea {
                  anchors.fill: parent
                  anchors.margins: -Style.space(4)
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    root.clearSearchFocus()
                    var next = Object.assign({}, root.dismissedPartialNotes)
                    next[root.browsedReciter.id] = true
                    root.dismissedPartialNotes = next
                  }
                }
              }
            }
          }

          // Empty state for Reciters / Favorites
          Text {
            Layout.fillWidth: true
            Layout.preferredHeight: Style.space(200)
            visible: browseList.count === 0
            textFormat: Text.PlainText
            text: root.browseTab === "favorites"
              ? "No favorites yet"
              : (root.browseTab === "reciter" ? "No reciters available" : "No matching surahs")
            color: Commons.Color.popups.text
            opacity: 0.55
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }

          // Scrollable List (cached model)
          ListView {
            id: browseList
            Layout.fillWidth: true
            Layout.preferredHeight: Style.space(200)
            visible: count > 0
            clip: true
            spacing: Style.space(2)
            model: root.browseListModel

            delegate: Rectangle {
              id: listRow
              width: browseList.width
              height: root.browseTab === "favorites" ? Style.space(44) : Style.space(32)
              radius: Style.cornerRadius

              readonly property bool isSurahTab: root.browseTab === "surah"
              readonly property bool isReciterTab: root.browseTab === "reciter"
              readonly property bool isFavTab: root.browseTab === "favorites"
              readonly property int itemSurahNum: isFavTab ? modelData.surahNum : (isSurahTab ? modelData.number : 0)
              readonly property string itemReciterId: isFavTab
                ? modelData.reciterId
                : (isSurahTab ? root.browsedReciter.id : modelData.id)
              readonly property bool isSelected: isFavTab
                ? (modelData.reciterId === root.currentReciterId && modelData.surahNum === root.currentSurahNum)
                : (isSurahTab
                    ? (itemReciterId === root.currentReciterId && modelData.number === root.currentSurahNum)
                    : (modelData.id === root.currentReciterId))
              readonly property bool installed: (isSurahTab || isFavTab)
                ? root.isSurahInstalled(itemReciterId, itemSurahNum)
                : !!root.reciterHasInstalled[modelData.id]
              readonly property bool allInstalled: isReciterTab ? root.areAllSurahsInstalled(modelData.id) : false
              readonly property bool ownedHere: (isSurahTab || isFavTab)
                ? root.isSurahOwned(itemReciterId, itemSurahNum)
                : root.hasOwnedForReciter(modelData.id)
              readonly property bool starred: (isSurahTab || isFavTab)
                ? root.isFavorite(itemReciterId, itemSurahNum)
                : root.isFavoriteReciter(modelData.id)
              readonly property bool isBulkTarget: isReciterTab && root.isBulkDownloading
                && root.pendingBulkReciterId === modelData.id

              color: isSelected
                ? Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.14)
                : (rowMouse.containsMouse
                    ? Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.06)
                    : "transparent")
              border.width: isSelected ? 1 : 0
              border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.45)

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.clearSearchFocus()
                  if (isSurahTab) {
                    root.savedPositionMs = 0
                    root.playSurah(modelData.number, root.browsedReciter.id, 0)
                  } else if (isFavTab) {
                    root.savedPositionMs = 0
                    root.playSurah(modelData.surahNum, modelData.reciterId, 0)
                  } else {
                    root.browseReciterId = modelData.id
                    root.browseTab = "surah"
                  }
                }
              }

              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.space(8)
                anchors.rightMargin: Style.space(6)
                spacing: Style.space(4)

                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: Style.space(1)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: isFavTab
                      ? (modelData.surahNum + ". " + modelData.surahName)
                      : (isSurahTab ? (modelData.number + ". " + modelData.name) : modelData.name)
                    color: Commons.Color.popups.text
                    opacity: isSelected ? 1.0 : (installed ? 1.0 : 0.45)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.body
                    font.bold: isSelected
                    elide: Text.ElideRight
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: isFavTab
                    textFormat: Text.PlainText
                    text: isFavTab ? modelData.reciterName : ""
                    color: Commons.Color.popups.text
                    opacity: isSelected ? 0.72 : (installed ? 0.65 : 0.35)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.caption
                    elide: Text.ElideRight
                  }
                }

                // Star button (favorite surah or favorite reciter)
                Button {
                  visible: (isSurahTab && root.browsedReciter.id !== "") || isFavTab || isReciterTab
                  text: starred ? "󰓎" : "󰓒"
                  opacity: starred ? 1.0 : 0.6
                  onClicked: {
                    root.clearSearchFocus()
                    if (isReciterTab) root.toggleFavoriteReciter(modelData.id)
                    else root.toggleFavorite(itemReciterId, itemSurahNum)
                  }
                }

                // Download button (single surah when not installed, or bulk download for reciter when not all installed)
                Button {
                  visible: !listRow.isBulkTarget && (((isSurahTab || isFavTab) && !installed && itemReciterId !== "") || (isReciterTab && !allInstalled))
                  text: "󰇚"
                  enabled: isReciterTab ? !root.isBulkDownloading : true
                  onClicked: {
                    root.clearSearchFocus()
                    if (isReciterTab) root.requestBulkDownload(modelData.id)
                    else root.requestDownload(itemSurahNum, itemReciterId)
                  }
                }

                // Circular progress for the reciter currently bulk-downloading in background.
                // Clicking it brings the download popup back with Cancel / Run in background.
                Item {
                  visible: listRow.isBulkTarget
                  Layout.preferredWidth: Style.space(24)
                  Layout.preferredHeight: Style.space(24)
                  Layout.rightMargin: Style.space(4)
                  Layout.leftMargin: Style.space(4)
                  implicitWidth: Style.space(24)
                  implicitHeight: Style.space(24)

                  Canvas {
                    id: bulkRingCanvas
                    anchors.centerIn: parent
                    width: Style.space(16)
                    height: Style.space(16)
                    antialiasing: true
                    readonly property real progress: root.pendingBulkTotal > 0
                      ? Math.max(0, Math.min(1, (QuranData.NO_OF_SURAHS - root.pendingBulkTotal + root.pendingBulkDone) / QuranData.NO_OF_SURAHS))
                      : 0
                    onProgressChanged: requestPaint()
                    onPaint: {
                      var ctx = getContext("2d")
                      ctx.reset()
                      var cx = width / 2
                      var cy = height / 2
                      var lineWidth = Math.max(1.5, width * 0.12)
                      var radius = Math.min(width, height) / 2 - lineWidth / 2
                      var col = Commons.Color.popups.text
                      ctx.lineWidth = lineWidth
                      ctx.lineCap = "round"
                      ctx.strokeStyle = Qt.rgba(col.r, col.g, col.b, 0.22)
                      ctx.beginPath()
                      ctx.arc(cx, cy, radius, 0, Math.PI * 2)
                      ctx.stroke()
                      if (progress > 0) {
                        ctx.strokeStyle = col
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * progress)
                        ctx.stroke()
                      }
                    }
                  }

                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      root.clearSearchFocus()
                      root.statusModalOpen = false
                      root.bulkRunningInBackground = false
                    }
                  }
                }

                // Delete button (only for files recorded as downloaded by this plugin)
                Button {
                  visible: ((isSurahTab || isFavTab) && installed && ownedHere && itemReciterId !== "") || (isReciterTab && allInstalled && ownedHere)
                  text: "󰩹"
                  opacity: 0.78
                  onClicked: {
                    root.clearSearchFocus()
                    if (isReciterTab) root.requestDeleteReciter(modelData.id)
                    else root.requestDeleteSurah(itemReciterId, itemSurahNum)
                  }
                }
              }
            }
          }
        }
      }

      // === ANALYTICS PAGE ===
      ColumnLayout {
        Layout.fillWidth: true
        visible: root.activePage === "analytics"
        spacing: Style.space(8)

        Text {
          textFormat: Text.PlainText
          text: "Listening Analytics"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          textFormat: Text.PlainText
          text: "Total listened: " + QuranData.formatDuration(root.totalListenedSeconds)
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }

        // Last 7 days listening history vertical block chart
        Item {
          id: historySection
          Layout.fillWidth: true
          implicitHeight: historyCol.implicitHeight
          readonly property var chartData: root.cachedLast7Days
          readonly property var hoveredEntry: (root.hoveredDayIndex >= 0 && root.hoveredDayIndex < chartData.days.length)
            ? chartData.days[root.hoveredDayIndex]
            : null

          ColumnLayout {
            id: historyCol
            width: parent.width
            spacing: Style.space(6)

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(8)

              Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: "LISTENING HISTORY"
                color: Commons.Color.popups.text
                opacity: 0.65
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                font.letterSpacing: 0.8
              }

              Rectangle {
                radius: Style.cornerRadius
                color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.05)
                border.width: 1
                border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, historySection.hoveredEntry ? 0.5 : 0.2)
                implicitWidth: hoverReadout.implicitWidth + Style.space(12)
                implicitHeight: hoverReadout.implicitHeight + Style.space(6)

                Text {
                  id: hoverReadout
                  anchors.centerIn: parent
                  textFormat: Text.PlainText
                  text: historySection.hoveredEntry
                    ? (historySection.hoveredEntry.day + ": " + QuranData.formatDuration(historySection.hoveredEntry.seconds))
                    : "Last 7 days"
                  color: Commons.Color.popups.text
                  opacity: historySection.hoveredEntry ? 1.0 : 0.6
                  font.family: Style.font.family
                  font.pixelSize: Style.font.caption
                }
              }
            }

            Row {
              Layout.fillWidth: true
              height: Style.space(76)
              spacing: Style.space(4)

              Repeater {
                model: historySection.chartData.days

                Item {
                  id: dayBarSlot
                  width: (historyCol.width - 6 * Style.space(4)) / 7
                  height: parent.height
                  readonly property real maxH: Style.space(50)
                  readonly property real ratio: historySection.chartData.maxSeconds > 0
                    ? Math.min(1, modelData.seconds / historySection.chartData.maxSeconds)
                    : 0
                  readonly property real barH: modelData.seconds > 0 ? Math.max(Style.space(4), ratio * maxH) : 0
                  readonly property bool hovered: root.hoveredDayIndex === index

                  Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width + Style.space(2)
                    height: parent.height - Style.space(16)
                    radius: Style.cornerRadius
                    color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, dayBarSlot.hovered ? 0.14 : 0)
                  }

                  Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: dayBaseline.top
                    anchors.bottomMargin: Style.space(2)
                    width: parent.width - Style.space(2)
                    height: dayBarSlot.barH
                    radius: Style.cornerRadius
                    color: Commons.Color.popups.text
                    opacity: dayBarSlot.hovered ? 1.0 : 0.85
                  }

                  Rectangle {
                    id: dayBaseline
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: dayLabel.top
                    anchors.bottomMargin: Style.space(4)
                    width: parent.width - Style.space(2)
                    height: Style.space(3)
                    radius: Style.cornerRadius
                    color: Commons.Color.popups.text
                    opacity: modelData.seconds > 0 ? 0.9 : 0.2
                  }

                  Text {
                    id: dayLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    textFormat: Text.PlainText
                    text: modelData.shortDay
                    color: Commons.Color.popups.text
                    opacity: dayBarSlot.hovered ? 1.0 : 0.55
                    font.family: Style.font.family
                    font.pixelSize: Math.max(9, Style.font.caption - 2)
                  }

                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.hoveredDayIndex = index
                    onExited: if (root.hoveredDayIndex === index) root.hoveredDayIndex = -1
                  }
                }
              }
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          text: "Top 5 Surahs"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: true
          opacity: 0.8
        }

        Repeater {
          model: root.cachedTopSurahs
          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: (index + 1) + ". " + modelData.label + " (" + QuranData.formatDuration(modelData.seconds) + ")"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }

        Text {
          textFormat: Text.PlainText
          text: "Top 5 Reciters"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: true
          opacity: 0.8
        }

        Repeater {
          model: root.cachedTopReciters
          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: (index + 1) + ". " + modelData.label + " (" + QuranData.formatDuration(modelData.seconds) + ")"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
      }

      // === SETTINGS PAGE ===
      ColumnLayout {
        Layout.fillWidth: true
        width: parent.width
        visible: root.activePage === "settings"
        spacing: Style.space(6)

        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: "Settings"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          text: "Download Save Location:"
          color: Commons.Color.popups.text
          opacity: 0.75
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }

        TextField {
          id: saveLocationField
          Layout.fillWidth: true
          Layout.maximumWidth: mainCol.width
          implicitWidth: 0
          clip: true
          text: root.draftSaveLocation
          rightPadding: saveDirBtn.visible ? (saveDirBtn.width + Style.space(8)) : Style.space(8)
          onTextChanged: root.draftSaveLocation = text
          onAccepted: root.applySaveLocation()

          Rectangle {
            id: saveDirBtn
            anchors.right: parent.right
            anchors.rightMargin: Style.space(4)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(26)
            height: Style.space(24)
            radius: Style.cornerRadius
            visible: String(root.draftSaveLocation || "").trim() !== root.saveLocation
            color: saveDirMouse.containsMouse
              ? Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.22)
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.12)

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "󰆓"
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            MouseArea {
              id: saveDirMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                root.clearSearchFocus()
                root.applySaveLocation()
              }
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          Layout.topMargin: Style.space(6)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: "Autoplay next surah"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          // Switch {
          //   checked: root.autoPlayNext
          //   onToggled: {
          //     root.autoPlayNext = checked
          //     root.saveState()
          //   }
          //   HoverHandler {
          //     cursorShape: Qt.PointingHandCursor
          //   }
          // }
          ToggleSwitch {
              checked: root.autoPlayNext
              onToggled: {
                  root.clearSearchFocus()
                  root.autoPlayNext = !root.autoPlayNext
                  root.saveState()
              }
              trackHeight: 20
          }
        }

        // Keybindings section (2 columns)
        Text {
          Layout.fillWidth: true
          Layout.topMargin: Style.space(8)
          textFormat: Text.PlainText
          text: "Keybindings"
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: true
          opacity: 0.85
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: Style.space(12)
          rowSpacing: Style.space(4)

          Repeater {
            model: [
              "Space — Play / Stop",
              "← / → — Seek -15s / +15s",
              "p / n — Prev / Next",
              "r — Repeat mode",
              "b — Toggle Browse",
              "f — Favorite",
              "a — Analytics",
              "s — Settings",
              "/ — Search",
              "Esc — Back / Close"
            ]
            Text {
              Layout.fillWidth: true
              textFormat: Text.PlainText
              text: modelData
              color: Commons.Color.popups.text
              opacity: 0.72
              font.family: Style.font.family
              font.pixelSize: Math.max(10, Style.font.caption - 1)
              elide: Text.ElideRight
            }
          }
        }
      }
    }

    // Download Confirmation Popup Overlay
    Rectangle {
      id: downloadModalOverlay
      anchors.fill: parent
      z: 20
      visible: root.downloadConfirmOpen
      color: Qt.rgba(0, 0, 0, 0)
      radius: Style.cornerRadius

      MouseArea {
        anchors.fill: parent
        onClicked: {
          root.clearSearchFocus()
          if (headProcess.running) headProcess.running = false
          root.checkingDownloadSize = false
          root.downloadConfirmOpen = false
        }
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(16), Style.space(280))
        implicitHeight: modalCol.implicitHeight + Style.space(20)
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.popups.border
        radius: Style.cornerRadius

        MouseArea {
          anchors.fill: parent
          // Swallow clicks inside modal card
        }

        ColumnLayout {
          id: modalCol
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: "Download Surah " + QuranData.getSurah(root.pendingDownloadSurah).name + " - " + QuranData.getReciter(root.pendingDownloadReciterId || root.currentReciterId).name
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: "Size: " + root.pendingDownloadSizeText
            color: Commons.Color.popups.text
            opacity: 0.85
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: "Save to: " + root.localFilePath(QuranData.getReciter(root.pendingDownloadReciterId || root.currentReciterId).name, root.pendingDownloadSurah)
            color: Commons.Color.popups.text
            opacity: 0.7
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Style.space(8)
            Button {
              text: "Cancel"
              onClicked: {
                root.clearSearchFocus()
                if (headProcess.running) headProcess.running = false
                root.checkingDownloadSize = false
                root.downloadConfirmOpen = false
              }
            }
            Button {
              text: "Download"
              enabled: !root.checkingDownloadSize
              onClicked: {
                root.clearSearchFocus()
                root.startDownload()
              }
            }
          }
        }
      }
    }

    // Bulk Download Confirmation Popup Overlay
    Rectangle {
      id: bulkDownloadModalOverlay
      anchors.fill: parent
      z: 21
      visible: root.bulkDownloadConfirmOpen
      color: Qt.rgba(0, 0, 0, 0)
      radius: Style.cornerRadius

      MouseArea {
        anchors.fill: parent
        onClicked: {
          root.clearSearchFocus()
          root.closeBulkDownloadConfirm()
        }
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(16), Style.space(280))
        implicitHeight: bulkModalCol.implicitHeight + Style.space(20)
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.popups.border
        radius: Style.cornerRadius

        MouseArea {
          anchors.fill: parent
          // Swallow clicks inside modal card
        }

        ColumnLayout {
          id: bulkModalCol
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: "Download remaining surahs for " + QuranData.getReciter(root.pendingBulkReciterId).name + "?"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.pendingBulkTotal + " surahs will be downloaded to " + root.saveLocation
            color: Commons.Color.popups.text
            opacity: 0.78
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            visible: root.checkingBulkSize || root.pendingBulkExpectedBytes > 0
            text: root.checkingBulkSize
              ? "Checking batch size..."
              : ((root.pendingBulkUnknownSizes > 0 ? "Estimated batch size: " : "Batch size: ")
                 + QuranData.formatBytes(root.pendingBulkExpectedBytes)
                 + (root.pendingBulkUnknownSizes > 0
                    ? " (up to; " + root.pendingBulkUnknownSizes + " size(s) unavailable)"
                    : ""))
            color: Commons.Color.popups.text
            opacity: 0.78
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            visible: root.checkingBulkSpace || root.pendingBulkAvailableBytes > 0
            text: root.checkingBulkSpace
              ? "Checking free disk space..."
              : ("Free space: " + QuranData.formatBytes(root.pendingBulkAvailableBytes)
                 + " (keeping at least " + QuranData.formatBytes(root.bulkMinFreeBytes) + " free)")
            color: Commons.Color.popups.text
            opacity: 0.78
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            visible: root.pendingBulkError !== ""
            text: root.pendingBulkError
            color: Commons.Color.urgent
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Style.space(8)
            Button {
              text: "Cancel"
              onClicked: {
                root.clearSearchFocus()
                root.closeBulkDownloadConfirm()
              }
            }
            Button {
              text: "Download All"
              enabled: !root.checkingBulkSize && !root.checkingBulkSpace && root.pendingBulkError === ""
              onClicked: {
                root.clearSearchFocus()
                root.startBulkDownload()
              }
            }
          }
        }
      }
    }

    // Bulk Download In-Progress Modal (Cancel / Run in background)
    Rectangle {
      id: bulkProgressOverlay
      anchors.fill: parent
      z: 24
      visible: root.isBulkDownloading && !root.bulkRunningInBackground
      color: Qt.rgba(0, 0, 0, 0)
      radius: Style.cornerRadius

      MouseArea {
        anchors.fill: parent
        // Do not dismiss on outside click while downloading
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(16), Style.space(280))
        implicitHeight: bulkProgressCol.implicitHeight + Style.space(20)
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.popups.border
        radius: Style.cornerRadius

        MouseArea {
          anchors.fill: parent
          // Swallow clicks inside modal card
        }

        ColumnLayout {
          id: bulkProgressCol
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: "Downloading " + QuranData.getReciter(root.pendingBulkReciterId).name
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: (QuranData.NO_OF_SURAHS - root.pendingBulkTotal +root.pendingBulkDone + 1) + " / " + QuranData.NO_OF_SURAHS + " surahs"
            color: Commons.Color.popups.text
            opacity: 0.8
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Style.space(8)
            Button {
              text: "Cancel"
              onClicked: {
                root.clearSearchFocus()
                root.cancelBulkDownload()
              }
            }
            Button {
              text: "Run in background"
              onClicked: {
                root.clearSearchFocus()
                root.statusModalOpen = false
                root.bulkRunningInBackground = true
              }
            }
          }
        }
      }
    }

    // Delete Confirmation Popup Overlay (Single Surah or Full Reciter)
    Rectangle {
      id: deleteModalOverlay
      anchors.fill: parent
      z: 22
      visible: root.deleteConfirmOpen
      color: Qt.rgba(0, 0, 0, 0)
      radius: Style.cornerRadius

      MouseArea {
        anchors.fill: parent
        onClicked: {
          root.clearSearchFocus()
          root.deleteConfirmOpen = false
        }
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(16), Style.space(280))
        implicitHeight: deleteModalCol.implicitHeight + Style.space(20)
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.popups.border
        radius: Style.cornerRadius

        MouseArea {
          anchors.fill: parent
          // Swallow clicks inside modal card
        }

        ColumnLayout {
          id: deleteModalCol
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.pendingDeleteIsBulk
              ? ("Delete all downloaded surahs for " + QuranData.getReciter(root.pendingDeleteReciterId).name + "?")
              : ("Delete Surah " + QuranData.getSurah(root.pendingDeleteSurahNum).name + " - " + QuranData.getReciter(root.pendingDeleteReciterId).name + "?")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.pendingDeleteIsBulk
              ? ("Removes plugin-recorded downloads for " + QuranData.getReciter(root.pendingDeleteReciterId).name + " only.")
              : ("Removes: " + root.localFilePath(QuranData.getReciter(root.pendingDeleteReciterId).name, root.pendingDeleteSurahNum))
            color: Commons.Color.popups.text
            opacity: 0.72
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Style.space(8)
            Button {
              text: "Cancel"
              onClicked: {
                root.clearSearchFocus()
                root.deleteConfirmOpen = false
              }
            }
            Button {
              text: "Delete"
              onClicked: {
                root.clearSearchFocus()
                root.confirmDelete()
              }
            }
          }
        }
      }
    }

    // Status Notification Popup Overlay
    Rectangle {
      id: statusModalOverlay
      anchors.fill: parent
      z: 23
      visible: root.statusModalOpen && !root.isBulkDownloading
      color: Qt.rgba(0, 0, 0, 0)
      radius: Style.cornerRadius

      MouseArea {
        anchors.fill: parent
        onClicked: {
          root.clearSearchFocus()
          root.statusModalOpen = false
        }
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(16), Style.space(280))
        implicitHeight: statusModalCol.implicitHeight + Style.space(20)
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Commons.Color.popups.border
        radius: Style.cornerRadius

        MouseArea {
          anchors.fill: parent
          // Swallow clicks inside modal card
        }

        ColumnLayout {
          id: statusModalCol
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.statusModalTitle
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: root.statusModalMessage
            color: Commons.Color.popups.text
            opacity: 0.85
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          RowLayout {
            Layout.alignment: Qt.AlignRight
            Button {
              text: "OK"
              onClicked: {
                root.clearSearchFocus()
                root.statusModalOpen = false
              }
            }
          }
        }
      }
    }

    // Clicking on non-interactive space unfocuses the search field
    MouseArea {
      anchors.fill: parent
      z: -1
      onPressed: root.clearSearchFocus()
    }
  }
}
