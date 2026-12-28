; 動作の記録。Debug=1 のときだけ書く。パスワード、ID、サービス名、窓の題名は渡さないこと

LogPath() {
    SplitPath(Cfg.path, , &dir)
    return dir "\debug.log"
}

Log(text) {
    if !Cfg.debug
        return
    try {
        ; 大きくなりすぎたら、古い記録を捨てる
        if FileExist(LogPath()) && FileGetSize(LogPath(), "K") > 512
            FileDelete(LogPath())
        FileAppend(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) " " text "`n", LogPath(), "UTF-8")
    }
}
