//! 日期、时间候选：打 riqi / shijian / xingqi（或英文 date / time）时，在首选词后面
//! 给出当前日期、时间的几种写法。
//!
//! 只认完整拼音，不认 rq、sj 这类简拼——它们太常见，平时打别的词会被打扰。
//! 当前时间由调用方（输入法插件）按本地时区传进来，这里不读系统时钟，方便测试。

/// 本地时间。weekday：0 = 星期日，1 = 星期一 …… 6 = 星期六。
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct LocalTime {
    pub year: i32,
    pub month: u32,
    pub day: u32,
    pub hour: u32,
    pub minute: u32,
    pub second: u32,
    pub weekday: u32,
}

/// 生成五笔日期时间候选；日期按本地日历跨月、跨年计算，不按秒数偏移。
pub fn wubi_formats(code: &str, now: &LocalTime) -> Vec<String> {
    let date = format!("{:04}-{:02}-{:02}", now.year, now.month, now.day);
    let time = format!("{:02}:{:02}:{:02}", now.hour, now.minute, now.second);
    match code {
        "jfuj" | "gmdh" => vec![format!("{date} {time}"), date, time],
        "jjad" | "wygd" | "wyjj" | "ivjj" => vec![date],
        "jtgd" | "uegd" | "jegd" | "rggd" => {
            let mut y = now.year;
            let mut m = now.month;
            let mut d = now.day;
            let steps: i32 = match code { "uegd" => -2, "jtgd" => -1, "rggd" => 2, _ => 1 };
            fn days(y: i32, m: u32) -> u32 {
                match m {
                    2 if y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) => 29,
                    2 => 28,
                    4 | 6 | 9 | 11 => 30,
                    _ => 31,
                }
            }
            for _ in 0..steps.abs() {
                if steps < 0 {
                    if d > 1 { d -= 1; } else {
                        if m == 1 { y -= 1; m = 12; } else { m -= 1; }
                        d = days(y, m);
                    }
                } else if d < days(y, m) { d += 1; } else {
                    d = 1;
                    if m == 12 { y += 1; m = 1; } else { m += 1; }
                }
            }
            vec![format!("{y:04}-{m:02}-{d:02}")]
        }
        _ => Vec::new(),
    }
}

const WEEKDAYS: [&str; 7] = ["日", "一", "二", "三", "四", "五", "六"];

/// 触发词本身是哪个词（riqi -> 日期）：日期时间的写法挂在它后面，它要排第一。英文触发词没有。
pub fn trigger_word(key: &str) -> Option<&'static str> {
    match key {
        "riqi" | "rq" => Some("日期"),
        "shijian" | "sj" => Some("时间"),
        "xingqi" => Some("星期"),
        _ => None,
    }
}

/// 触发词（拼音或英文，小写、不带隔音符）对应的候选；不是触发词时返回空。
pub fn candidates(key: &str, now: &LocalTime) -> Vec<String> {
    let key: String = key
        .chars()
        .filter(|c| !matches!(c, '\'' | ' '))
        .flat_map(char::to_lowercase)
        .collect();
    let LocalTime {
        year: y,
        month: mo,
        day: d,
        hour: h,
        minute: mi,
        second: s,
        weekday,
    } = *now;
    let week = WEEKDAYS[(weekday % 7) as usize];
    match key.as_str() {
        "riqi" | "rq" | "date" => vec![
            format!("{y}年{mo}月{d}日"),
            format!("{y}-{mo:02}-{d:02}"),
            format!("{y}/{mo:02}/{d:02}"),
            format!("{y}.{mo:02}.{d:02}"),
            format!("{y}{mo:02}{d:02}"),
            format!("{mo}月{d}日"),
            format!("{y}年{mo}月{d}日 星期{week}"),
        ],
        "shijian" | "sj" | "time" => vec![
            format!("{h:02}:{mi:02}"),
            format!("{h:02}:{mi:02}:{s:02}"),
            format!("{y}-{mo:02}-{d:02} {h:02}:{mi:02}"),
            format!("{y}-{mo:02}-{d:02} {h:02}:{mi:02}:{s:02}"),
            format!("{h}时{mi}分"),
            format!("{y}年{mo}月{d}日 {h:02}:{mi:02}"),
        ],
        "xingqi" => vec![format!("星期{week}"), format!("周{week}")],
        _ => Vec::new(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn now() -> LocalTime {
        LocalTime {
            year: 2026,
            month: 11,
            day: 10,
            hour: 9,
            minute: 5,
            second: 1,
            weekday: 2,
        }
    }

    #[test]
    fn wubi_relative_dates_cross_month_year_and_leap_days() {
        let mut t = now();
        t.year = 2024; t.month = 3; t.day = 1;
        assert_eq!(wubi_formats("jtgd", &t), ["2024-02-29"]);
        assert_eq!(wubi_formats("uegd", &t), ["2024-02-28"]);
        t.year = 2026; t.month = 1; t.day = 1;
        assert_eq!(wubi_formats("jtgd", &t), ["2025-12-31"]);
        assert_eq!(wubi_formats("uegd", &t), ["2025-12-30"]);
        t.year = 2100; t.month = 3; t.day = 1;
        assert_eq!(wubi_formats("jtgd", &t), ["2100-02-28"]);
        t.year = 2026; t.month = 12; t.day = 31;
        assert_eq!(wubi_formats("jegd", &t), ["2027-01-01"]);
        assert_eq!(wubi_formats("jjad", &t), ["2026-12-31"]);
        for code in ["wygd", "wyjj", "ivjj"] {
            assert_eq!(wubi_formats(code, &t), ["2026-12-31"]);
        }
        assert_eq!(wubi_formats("rggd", &t), ["2027-01-02"]);
        t.year = 2024; t.month = 2; t.day = 28;
        assert_eq!(wubi_formats("rggd", &t), ["2024-03-01"]);
    }

    #[test]
    fn date_formats() {
        let c = candidates("riqi", &now());
        assert_eq!(c[0], "2026年11月10日");
        assert!(c.contains(&"2026-11-10".to_string()));
        assert!(c.contains(&"2026/11/10".to_string()));
        assert!(c.contains(&"2026.11.10".to_string()));
        assert!(c.contains(&"20261110".to_string()));
        assert!(c.contains(&"2026年11月10日 星期二".to_string()));
        assert_eq!(candidates("date", &now()), c);
        assert_eq!(candidates("ri'qi", &now()), c);
    }

    #[test]
    fn time_formats() {
        let c = candidates("shijian", &now());
        assert_eq!(c[0], "09:05");
        assert!(c.contains(&"09:05:01".to_string()));
        assert!(c.contains(&"2026-11-10 09:05".to_string()));
        assert!(c.contains(&"9时5分".to_string()));
        assert_eq!(candidates("TIME", &now()), c);
    }

    #[test]
    fn weekday() {
        assert_eq!(candidates("xingqi", &now()), vec!["星期二", "周二"]);
        let sunday = LocalTime {
            weekday: 0,
            ..now()
        };
        assert_eq!(candidates("xingqi", &sunday)[0], "星期日");
    }

    #[test]
    fn abbreviations_do_not_trigger() {
        assert_eq!(candidates("rq", &now()), candidates("riqi", &now()));
        assert_eq!(candidates("sj", &now()), candidates("shijian", &now()));
        for key in ["xq", "riq", "shij", "dat", ""] {
            assert!(candidates(key, &now()).is_empty(), "{key} 不该出日期时间");
        }
    }
}
