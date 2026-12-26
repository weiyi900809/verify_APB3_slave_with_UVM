# Verilog／SystemVerilog：`wire`、`reg`、`logic` 的差別

## 1. 三種宣告怎麼分？

| 關鍵字 | 意思 | 常見用法 |
| --- | --- | --- |
| `wire` | 一種 net（連線）。值由驅動來源決定，自己不保存上一個值。 | 由 `assign` 持續驅動，或連接另一個 module 的輸出。 |
| `reg` | Verilog 的四態變數。名字像 register，但不一定會合成成暫存器。 | 可在 `always` 區塊內賦值，用來描述組合邏輯或時序邏輯。 |
| `logic` | SystemVerilog 的四態資料型別，可表示 `0`、`1`、`X`、`Z`。在 module 內單獨寫 `logic x;` 時，`x` 是變數。 | 一般單一驅動來源的 RTL 訊號可以用 `logic`，例如由 `always_comb`、`always_ff` 或單一 `assign` 驅動。不要對同一個變數混用 `assign` 和 `always`。 |

## 2. 用 FIFO 的兩個輸出來記

| FIFO 訊號 | 原本怎麼賦值？ | Verilog 宣告 | SystemVerilog 宣告 |
| --- | --- | --- | --- |
| `o_data` | 在 `always` 區塊內賦值 | `output reg` | `output logic` |
| `o_buf_full` | 由單一 `assign` 持續驅動 | `output wire` | `output logic` |

在這個 FIFO 的寫法裡，只要保留原本的位寬和賦值方式，兩個輸出都可以改用 `output logic`，不會因此改變硬體行為。

## 3. `logic` 會不會合成成 DFF？

看 RTL 怎麼賦值，不是看宣告的名字。下面兩個訊號都宣告成 `logic`，但只有 `q` 描述 DFF。

```systemverilog
logic y, q;

assign y = a & b;  // 組合邏輯：y 持續反映 a & b

always_ff @(posedge clk)
    q <= d;        // 時序邏輯：q 在時脈上升緣取樣 d
```

同樣地，`reg` 也不等於 DFF。用 `reg` 搭配 `always @(*)`，並在所有分支都完整賦值，就可以描述組合邏輯。

## 4. `logic` 能不能取代所有 `wire`？

不能一律取代。例如雙向 `inout` 必須使用 net；如果需要解析多個驅動來源，也要用 `wire` 等 net 型別。

```systemverilog
logic x;         // 變數，資料型別是 logic
wire logic bus;  // net，資料型別也是 logic
```

`wire` 指定它是連線，`logic` 指定它是四態資料型別。兩個關鍵字描述的是不同事情，所以不互斥。

## 5. 面試口述版

> 在 Verilog 裡，`wire` 是連線，通常由 `assign` 或 module 的輸出驅動；`reg` 是能在 `always` 裡賦值的變數，不一定是暫存器。在 SystemVerilog 裡，單一驅動來源的訊號通常可以用 `logic`。會不會合成成 DFF，要看 RTL 是否描述了在時脈邊緣取樣並保持資料的行為，不是看宣告寫 `reg` 還是 `logic`。

----------
----------



##  DV Regression 是什麼？

在 DV（Design Verification，設計驗證）裡，Regression 就是「回歸測試」：批次跑一組事先選好的測試，確認修改 RTL 或 Testbench 後，有沒有把原本正常的功能弄壞。這組測試可以只包含幾個基本案例，也可以是完整測試集。

### 用 APB3 Driver 當例子

假設我改了 Driver 等待 `PREADY` 的方式，可以分兩步檢查：

1. **重跑原本失敗的案例**：再送一次 `0x00 → 0x01 → 0x02`，看 `0x01` 這筆有沒有在自己的 Access 階段完成握手。這一步是確認「原本的問題修好了嗎？」
2. **跑一組相關測試**：再跑單筆讀、單筆寫、連續讀取；如果環境有支援，也跑有 wait state 的案例。這一步是確認「修正後，有沒有讓其他原本通過的案例變成 Fail？」

原本失敗的案例也可以留在 Regression 裡，之後一起跑，避免同一個問題再出現卻沒被發現。

### 常見的 Regression 範圍

| 類型 | 用途 |
| --- | --- |
| Smoke regression | 跑少量基本測試，快速確認主要功能還能運作。 |
| Nightly regression | 通常在晚上跑較完整的一批測試。隨機測試可用不同的 `seed`（隨機種子）跑多次，產生不同的刺激，再彙整 Pass／Fail 和 Coverage（覆蓋率）。 |

### 面試口述版

> Regression 就是批次跑一組測試，確認 RTL 或 Testbench 改動後，原本正常的功能沒有被改壞。以我的 APB3 專題為例，如果修改 Driver 的握手，我會先重跑原本漏掉 `0x01` 的案例確認修正，再跑其他讀寫測試，檢查有沒有影響既有情境。

-------
-------

##  SystemVerilog 的 `struct` 是什麼？

`struct`（結構體）用來把同一筆資料的不同欄位包在一起。例如，一筆 transaction 有 `addr` 和 `data`，可以用一個 `txn` 代表整筆，再用 `txn.addr` 和 `txn.data` 分別存取欄位，不需要用 `class`。

### 宣告與使用

```systemverilog
typedef struct packed {
    logic [7:0] addr;
    logic [7:0] data;
} txn_t;

txn_t txn;
txn_t txn_copy;

initial begin
    txn.addr = 8'h28;
    txn.data = 8'hA5;

    txn_copy = txn;  // 複製整筆，不必逐一複製欄位

    $display("addr=0x%02h data=0x%02h", txn.addr, txn.data);
end
```

| 寫法 | 意思 |
| --- | --- |
| `typedef struct packed { ... } txn_t;` | 定義名為 `txn_t` 的型別，說明一筆資料有哪些欄位；這行還沒宣告變數。 |
| `txn_t txn;` | 用 `txn_t` 型別宣告變數 `txn`。 |
| `txn.addr` | 用 `.` 選取 `txn` 的 `addr` 欄位。 |
| `txn_copy = txn;` | 把整筆 `txn` 複製到另一個同型別的變數。 |

### `packed` 是什麼意思？

`packed` 表示欄位緊密排列成一個位元向量。本例的 `addr` 和 `data` 各是 8 bits，所以整筆是 16 bits。

- `addr` 先宣告，位於高 8 bits `[15:8]`。
- `data` 後宣告，位於低 8 bits `[7:0]`。
- `addr = 8'h28`、`data = 8'hA5` 時，整筆可視為 `16'h28A5`。

不寫 `packed` 時，預設是 `unpacked struct`。一樣可以用 `txn.addr` 選欄位，但不能直接把整個結構體視為上述連續的 16-bit 向量。

### 搭配陣列

```systemverilog
txn_t txns [0:19];
```

這表示陣列有 20 筆 transaction。`txns[2].addr` 是先用 `[2]` 選第 3 筆，再用 `.addr` 選那筆的位址欄位。

口訣：陣列用索引選「哪一筆」；結構體用欄位名選「這一筆的哪個部分」。

### 面試口述版

> `struct` 可以把相關欄位包成一筆資料，例如把 `addr` 和 `data` 包成一筆 transaction。可以用 `.` 取個別欄位，也可以整筆賦值。加上 `packed` 後，整筆還能視為一個連續的位元向量。

-------
-------

## `@(signal)` 和 `wait(signal)` 有什麼差別？

假設 `signal` 是一般的 1-bit 訊號：`@` 等的是事件，`wait` 等的是條件成立。最容易分辨的情境是：**如果執行到這行時 `signal` 已經是 `1`，`wait(signal)` 立刻往下跑，`@(signal)` 還會等下一次值改變。**

| 寫法 | 什麼時候往下執行？ | 執行到這行時，`signal` 已是 `1` |
| --- | --- | --- |
| `@(signal);` | 等下一次值改變；`0 → 1` 和 `1 → 0` 都可以。 | 繼續等。下一次如果變成 `0`，就會往下跑。 |
| `wait(signal);` | 條件為真時，也就是這裡的 `signal` 為 `1`。 | 立刻往下跑，不需要等值改變。 |
| `@(posedge signal);` | 等下一次上升緣；只看 `0`、`1` 時，就是 `0 → 1`。 | 繼續等。變成 `0` 不算，要等之後再升到 `1`。 |

### 用 APB3 Driver 當例子

```systemverilog
wait (cb.PREADY == 1'b1);
```

這行只問「`cb.PREADY` 現在是不是 `1`？」不會等到本筆 Access 的取樣邊緣。如果 Driver 執行到這行時，`cb.PREADY` 還保留上一筆取樣到的 `1`，它就會立刻往下跑，可能提早把本筆交易當成完成。

也不能只改成 `@(posedge cb.PREADY)`。如果 `PREADY` 一直維持為高，本筆交易照樣可以在有效的 Access 取樣邊緣完成，不需要 `PREADY` 再跳一次。

用 Clocking Block 時，應等到本筆 Access 的 `@(cb)` 取樣事件，再檢查當次取樣的 `cb.PREADY`。如果還沒 ready，就等下一個 `@(cb)` 再檢查。

### 面試口述版

> `@(signal)` 是等值改變，`@(posedge signal)` 是等下一次上升緣，`wait(signal)` 是等條件成立。如果訊號早就為 `1`，`wait` 不會卡住，但 `@` 還是要等下一個符合的事件。同步握手要等的是有效的時脈取樣點，不是等 `ready` 自己跳變。


-------
-------


# 面試筆記：ROM、SRAM、DRAM、Flash 的差別與用途

面試先抓兩條線：**斷電會不會掉資料**，以及**資料怎麼讀寫**。

- SRAM、DRAM 都是揮發性記憶體：斷電後不保留資料。SRAM 不用 Refresh，DRAM 要。
- ROM、Flash 都是非揮發性記憶體：斷電後仍能保留資料。傳統 Mask ROM 不能改寫；Flash 可以重新寫入，但有擦除限制。

## 1. 四種記憶體比較

| 類型 | 斷電後保留？ | 主要特性 | 典型用途 |
| --- | --- | --- | --- |
| ROM（唯讀記憶體） | 是 | 以傳統 Mask ROM 為例，內容在製造時決定，出廠後不能改寫。 | 固定的開機程式、常數表。 |
| SRAM（靜態 RAM） | 否 | 用電晶體電路維持 `0` 或 `1`。持續供電就能保存資料，不必定期 Refresh。一般存取延遲低，但每 bit 較占面積。 | CPU Cache、高速 Buffer。 |
| DRAM（動態 RAM） | 否 | 用電容的電荷存資料。電荷會逐漸流失，因此即使持續供電也要定期 Refresh。每 bit 較省面積，適合做大容量。 | 電腦主記憶體，例如 DDR；行動裝置常用 LPDDR。 |
| Flash（快閃記憶體） | 是 | 可以重新寫入，但不像 RAM 那樣能任意覆寫。需要擦除時，通常以區塊為單位，且有一定的擦寫壽命。 | 可更新的韌體、SSD、記憶卡。 |

容易搞混的兩點：

- SRAM 的「靜態」是指有電時不用定期刷新，不是指斷電後還能保留資料。
- Refresh 不是 Reset。DRAM 的 Refresh 是補回逐漸流失的電荷，以保留原本的資料，不是把資料清空或恢復成初始值。

## 2. Flash：NOR 和 NAND 怎麼分？

| 類型 | 存取特性 | 典型用途 |
| --- | --- | --- |
| NOR Flash | 擅長按位址讀取。處理器與介面支援時，可以直接從 Flash 取指執行，不用先搬到 RAM。這叫 XIP（Execute In Place，原地執行）。 | 開機程式、可更新的韌體。 |
| NAND Flash | 密度高，適合大容量儲存。典型 Raw NAND 以 Page（頁）為讀取與寫入單位，以 Block（區塊）為擦除單位；一個 Block 包含多個 Page。 | SSD、記憶卡。 |

## 3. 用開機情境串起來

以一個可能的系統為例：

1. **Mask ROM**：存放固定的第一段開機程式。
2. **Flash**：存放可更新的韌體，開機時由開機程式載入。
3. **DRAM**：提供大容量工作空間，存放執行中的程式和資料。
4. **SRAM Cache**：讓 CPU 能以較低的延遲取得常用的指令或資料。

## 4. 面試口述版

> SRAM 和 DRAM 都是揮發性記憶體。SRAM 通電時不用 Refresh、存取延遲低，所以常做 Cache；DRAM 用電容存資料，要定期 Refresh，但密度高，所以常做主記憶體。傳統 Mask ROM 斷電後仍能保留資料，但出廠後不能改寫；Flash 也能在斷電後保留資料，而且可以擦寫。NOR Flash 常放可更新的韌體，NAND Flash 則常用在 SSD 這類大容量儲存。





