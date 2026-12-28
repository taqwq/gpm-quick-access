; Windows の UI Automation（画面読み上げ用の公式の仕組み）を呼ぶ最小限の関数。64bit 専用。
class Uia {
    static BY_NAME := 30005, BY_TYPE := 30003, BY_ID := 30011, BY_CLASS := 30012
    static IS_PASSWORD := 30019, HAS_FOCUS := 30008, IS_READONLY := 30046
    static EDIT := 50004, BUTTON := 50000, LINK := 50005, COMBO := 50003, DOCUMENT := 50030
    static root := 0

    static Api() {
        if !this.root
            this.root := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        return this.root
    }

    static FromWindow(hwnd) {
        ComCall(6, this.Api(), "ptr", hwnd, "ptr*", &el := 0)
        return el ? ComValue(13, el) : 0
    }

    static Condition(prop, value) {
        v := Buffer(24, 0), bstr := 0
        if value is Integer
            NumPut("ushort", 3, v), NumPut("int", value, v, 8)
        else if value = "true" && (prop = this.IS_PASSWORD || prop = this.HAS_FOCUS)
            NumPut("ushort", 11, v), NumPut("short", -1, v, 8)
        else
            bstr := DllCall("oleaut32\SysAllocString", "wstr", value, "ptr"), NumPut("ushort", 8, v), NumPut("ptr", bstr, v, 8)
        try ComCall(23, this.Api(), "int", prop, "ptr", v, "ptr*", &cond := 0)
        finally {
            if bstr
                DllCall("oleaut32\SysFreeString", "ptr", bstr)
        }
        return ComValue(13, cond)
    }

    ; 種類が types のどれかに当たる部品を、画面での並び順のまま返す
    static AllOf(el, types*) {
        cond := this.Condition(this.BY_TYPE, types[1])
        loop types.Length - 1 {
            ComCall(28, this.Api(), "ptr", cond, "ptr", this.Condition(this.BY_TYPE, types[A_Index + 1]), "ptr*", &both := 0)
            cond := ComValue(13, both)
        }
        return this.Find(el, cond)
    }

    static Focused() {
        ComCall(8, this.Api(), "ptr*", &el := 0)
        return el ? ComValue(13, el) : 0
    }

    static First(el, prop, value) {
        ComCall(5, el, "int", 4, "ptr", this.Condition(prop, value), "ptr*", &found := 0)
        return found ? ComValue(13, found) : 0
    }

    static All(el, prop, value) => this.Find(el, this.Condition(prop, value))

    static Find(el, cond) {
        out := []
        ComCall(6, el, "int", 4, "ptr", cond, "ptr*", &arr := 0)
        if !arr
            return out
        arr := ComValue(13, arr)
        ComCall(3, arr, "int*", &count := 0)
        loop count {
            ComCall(4, arr, "int", A_Index - 1, "ptr*", &item := 0)
            out.Push(ComValue(13, item))
        }
        return out
    }

    static Name(el) => this.Str(23, el)
    static ClassName(el) => this.Str(30, el)
    static AutomationId(el) => this.Str(29, el)
    static Type(el) {
        ComCall(21, el, "int*", &type := 0)
        return type
    }
    ; はい・いいえの性質を読む。アプリが答えないときは unknown を返す
    static Flag(el, prop, unknown := false) {
        v := Buffer(24, 0)
        ComCall(10, el, "int", prop, "ptr", v)
        known := NumGet(v, 0, "ushort") = 11, on := NumGet(v, 8, "short") != 0
        DllCall("oleaut32\VariantClear", "ptr", v)
        return known ? on : unknown
    }
    static Focus(el) => ComCall(3, el)

    ; ブラウザーのページの中にある部品か（ページは「文書」の種類になっている）
    static InPage(el) {
        ComCall(16, this.Api(), "ptr*", &walker := 0)
        walker := ComValue(13, walker)
        while el {
            if this.Type(el) = this.DOCUMENT
                return true
            ComCall(3, walker, "ptr", el, "ptr*", &parent := 0)
            el := parent ? ComValue(13, parent) : 0
        }
        return false
    }

    static Pattern(el, id, iid) {
        ComCall(16, el, "int", id, "ptr*", &p := 0)
        return p ? ComObjQuery(ComValue(13, p), iid) : 0
    }
    static ValueOf(el) => this.Pattern(el, 10002, "{A94CD8B1-0844-4CD6-9D2D-640537AB39E9}")

    static GetValue(el) => (p := this.ValueOf(el)) ? this.Str(4, p) : ""
    static SetValue(el, text) {
        if !(p := this.ValueOf(el))
            throw Error("ValuePattern がない")
        bstr := DllCall("oleaut32\SysAllocString", "wstr", text, "ptr")
        try ComCall(3, p, "ptr", bstr)
        finally DllCall("oleaut32\SysFreeString", "ptr", bstr)
    }
    static Invoke(el) => ComCall(3, this.Pattern(el, 10000, "{FB377FBE-8EA6-46D5-9C73-6499642D3059}"))

    static Str(index, obj) {
        ComCall(index, obj, "ptr*", &bstr := 0)
        if !bstr
            return ""
        s := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "ptr", bstr)
        return s
    }
}
