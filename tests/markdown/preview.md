# 運転記録

**午前の点検**で、温度と圧力を確認しました。

- 温度計を読む
- 測定値を記録する

| 時刻  | 温度   |
|-------|--------|
| 09:00 | 22 °C  |
| 12:00 | 24 °C  |

```python
def celsius(kelvin):
    return kelvin - 273.15
```

## ローカル画像

![PNG の温度計](gauge.png)
![JPEG の温度計](gauge.jpg)
![SVG の温度計](gauge.svg)

## フローチャート

```mermaid
flowchart LR
    A[測定] --> B[記録]
```

## シーケンス図

```mermaid
sequenceDiagram
    Sensor->>Logger: 温度を送信
    Logger-->>Sensor: 記録完了
```

## クラス図

```mermaid
classDiagram
    Sensor --> Reading
    Reading : float temperature
```
