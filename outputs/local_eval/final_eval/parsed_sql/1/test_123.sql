-- ===== Commit 123 =====
-- Source:  - 

-- --- Test Case 1 ---
-- Setup
DROP TABLE IF EXISTS test_heap_update_vm CASCADE;
CREATE TABLE test_heap_update_vm (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_vm SELECT generate_series(1, 1000), 'initial';
VACUUM test_heap_update_vm; -- Ensure visibility map is set

-- Execution: Perform an UPDATE that triggers heap_update with otherBuffer locking
UPDATE test_heap_update_vm SET val = 'updated' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_vm CASCADE;

-- --- Test Case 2 ---
-- Setup
DROP TABLE IF EXISTS test_heap_update_contention CASCADE;
CREATE TABLE test_heap_update_contention (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_contention SELECT generate_series(1, 100), 'initial';

-- Create contention by holding a lock on the otherBuffer in another session
-- (simulated by using a concurrent transaction)
BEGIN;
UPDATE test_heap_update_contention SET val = 'locked' WHERE id = 2;
-- In same session, perform update that will need otherBuffer
UPDATE test_heap_update_contention SET val = 'updated' WHERE id = 1;
COMMIT;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_contention CASCADE;

-- --- Test Case 3 ---
-- Setup
DROP TABLE IF EXISTS test_heap_update_freespace CASCADE;
CREATE TABLE test_heap_update_freespace (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_freespace SELECT generate_series(1, 100), repeat('x', 1000);
-- Fill pages to near capacity
UPDATE test_heap_update_freespace SET val = repeat('y', 2000) WHERE id = 1;

-- Execution: Perform an UPDATE that might cause free space check to fail
UPDATE test_heap_update_freespace SET val = repeat('z', 3000) WHERE id = 2;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_freespace CASCADE;

-- --- Test Case 4 ---
-- Setup
DROP TABLE IF EXISTS test_heap_update_vm_change CASCADE;
CREATE TABLE test_heap_update_vm_change (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_vm_change SELECT generate_series(1, 100), 'initial';
VACUUM test_heap_update_vm_change; -- Set all-visible flags

-- Execution: Perform UPDATE that triggers VM pin acquisition for otherBuffer
UPDATE test_heap_update_vm_change SET val = 'updated' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_vm_change CASCADE;

-- --- Test Case 5 ---
-- Setup
DROP TABLE IF EXISTS test_heap_update_extend CASCADE;
CREATE TABLE test_heap_update_extend (id INT PRIMARY KEY, val TEXT);
INSERT INTO test_heap_update_extend SELECT generate_series(1, 100), 'initial';
-- Delete some rows to create space for extension
DELETE FROM test_heap_update_extend WHERE id > 90;
VACUUM test_heap_update_extend;

-- Execution: Perform UPDATE that requires extending the relation
UPDATE test_heap_update_extend SET val = 'extended' WHERE id = 1;

-- Teardown
DROP TABLE IF EXISTS test_heap_update_extend CASCADE;

-- --- Test Case 6 ---
-- Setup: Table with low fillfactor so pages fill up faster
DROP TABLE IF EXISTS test_hio_overflow CASCADE;
CREATE TABLE test_hio_overflow (id INT, filler TEXT) WITH (fillfactor = 50);
-- Execution: Single multi-row INSERT with 199 narrow rows followed by 1 very wide row
-- The narrow rows fill pages one by one; the wide row (#200) won't fit on the hinted page
-- This triggers: if (len > PageGetHeapFreeSpace(page)) → UnlockReleaseBuffer + goto loop
INSERT INTO test_hio_overflow VALUES
(1,repeat('a',50)),(2,repeat('b',50)),(3,repeat('c',50)),(4,repeat('d',50)),(5,repeat('e',50)),
(6,repeat('f',50)),(7,repeat('g',50)),(8,repeat('h',50)),(9,repeat('i',50)),(10,repeat('j',50)),
(11,repeat('k',50)),(12,repeat('l',50)),(13,repeat('m',50)),(14,repeat('n',50)),(15,repeat('o',50)),
(16,repeat('p',50)),(17,repeat('q',50)),(18,repeat('r',50)),(19,repeat('s',50)),(20,repeat('t',50)),
(21,repeat('u',50)),(22,repeat('v',50)),(23,repeat('w',50)),(24,repeat('x',50)),(25,repeat('y',50)),
(26,repeat('z',50)),(27,repeat('A',50)),(28,repeat('B',50)),(29,repeat('C',50)),(30,repeat('D',50)),
(31,repeat('E',50)),(32,repeat('F',50)),(33,repeat('G',50)),(34,repeat('H',50)),(35,repeat('I',50)),
(36,repeat('J',50)),(37,repeat('K',50)),(38,repeat('L',50)),(39,repeat('M',50)),(40,repeat('N',50)),
(41,repeat('O',50)),(42,repeat('P',50)),(43,repeat('Q',50)),(44,repeat('R',50)),(45,repeat('S',50)),
(46,repeat('T',50)),(47,repeat('U',50)),(48,repeat('V',50)),(49,repeat('W',50)),(50,repeat('X',50)),
(51,repeat('Y',50)),(52,repeat('Z',50)),(53,repeat('0',50)),(54,repeat('1',50)),(55,repeat('2',50)),
(56,repeat('3',50)),(57,repeat('4',50)),(58,repeat('5',50)),(59,repeat('6',50)),(60,repeat('7',50)),
(61,repeat('8',50)),(62,repeat('9',50)),(63,repeat('aa',50)),(64,repeat('bb',50)),(65,repeat('cc',50)),
(66,repeat('dd',50)),(67,repeat('ee',50)),(68,repeat('ff',50)),(69,repeat('gg',50)),(70,repeat('hh',50)),
(71,repeat('ii',50)),(72,repeat('jj',50)),(73,repeat('kk',50)),(74,repeat('ll',50)),(75,repeat('mm',50)),
(76,repeat('nn',50)),(77,repeat('oo',50)),(78,repeat('pp',50)),(79,repeat('qq',50)),(80,repeat('rr',50)),
(81,repeat('ss',50)),(82,repeat('tt',50)),(83,repeat('uu',50)),(84,repeat('vv',50)),(85,repeat('ww',50)),
(86,repeat('xx',50)),(87,repeat('yy',50)),(88,repeat('zz',50)),(89,repeat('AAA',50)),(90,repeat('BBB',50)),
(91,repeat('CCC',50)),(92,repeat('DDD',50)),(93,repeat('EEE',50)),(94,repeat('FFF',50)),(95,repeat('GGG',50)),
(96,repeat('HHH',50)),(97,repeat('III',50)),(98,repeat('JJJ',50)),(99,repeat('KKK',50)),(100,repeat('LLL',50)),
(101,repeat('MMM',50)),(102,repeat('NNN',50)),(103,repeat('OOO',50)),(104,repeat('PPP',50)),(105,repeat('QQQ',50)),
(106,repeat('RRR',50)),(107,repeat('SSS',50)),(108,repeat('TTT',50)),(109,repeat('UUU',50)),(110,repeat('VVV',50)),
(111,repeat('WWW',50)),(112,repeat('XXX',50)),(113,repeat('YYY',50)),(114,repeat('ZZZ',50)),(115,repeat('000',50)),
(116,repeat('111',50)),(117,repeat('222',50)),(118,repeat('333',50)),(119,repeat('444',50)),(120,repeat('555',50)),
(121,repeat('666',50)),(122,repeat('777',50)),(123,repeat('888',50)),(124,repeat('999',50)),(125,repeat('aaaa',50)),
(126,repeat('bbbb',50)),(127,repeat('cccc',50)),(128,repeat('dddd',50)),(129,repeat('eeee',50)),(130,repeat('ffff',50)),
(131,repeat('gggg',50)),(132,repeat('hhhh',50)),(133,repeat('iiii',50)),(134,repeat('jjjj',50)),(135,repeat('kkkk',50)),
(136,repeat('llll',50)),(137,repeat('mmmm',50)),(138,repeat('nnnn',50)),(139,repeat('oooo',50)),(140,repeat('pppp',50)),
(141,repeat('qqqq',50)),(142,repeat('rrrr',50)),(143,repeat('ssss',50)),(144,repeat('tttt',50)),(145,repeat('uuuu',50)),
(146,repeat('vvvv',50)),(147,repeat('wwww',50)),(148,repeat('xxxx',50)),(149,repeat('yyyy',50)),(150,repeat('zzzz',50)),
(151,repeat('AAAA',50)),(152,repeat('BBBB',50)),(153,repeat('CCCC',50)),(154,repeat('DDDD',50)),(155,repeat('EEEE',50)),
(156,repeat('FFFF',50)),(157,repeat('GGGG',50)),(158,repeat('HHHH',50)),(159,repeat('IIII',50)),(160,repeat('JJJJ',50)),
(161,repeat('KKKK',50)),(162,repeat('LLLL',50)),(163,repeat('MMMM',50)),(164,repeat('NNNN',50)),(165,repeat('OOOO',50)),
(166,repeat('PPPP',50)),(167,repeat('QQQQ',50)),(168,repeat('RRRR',50)),(169,repeat('SSSS',50)),(170,repeat('TTTT',50)),
(171,repeat('UUUU',50)),(172,repeat('VVVV',50)),(173,repeat('WWWW',50)),(174,repeat('XXXX',50)),(175,repeat('YYYY',50)),
(176,repeat('ZZZZ',50)),(177,repeat('1111',50)),(178,repeat('2222',50)),(179,repeat('3333',50)),(180,repeat('4444',50)),
(181,repeat('5555',50)),(182,repeat('6666',50)),(183,repeat('7777',50)),(184,repeat('8888',50)),(185,repeat('9999',50)),
(186,repeat('0000',50)),(187,repeat('abc1',50)),(188,repeat('abc2',50)),(189,repeat('abc3',50)),(190,repeat('abc4',50)),
(191,repeat('abc5',50)),(192,repeat('abc6',50)),(193,repeat('abc7',50)),(194,repeat('abc8',50)),(195,repeat('abc9',50)),
(196,repeat('abc0',50)),(197,repeat('XYZ1',50)),(198,repeat('XYZ2',50)),(199,repeat('XYZ3',50)),
-- Wide row #200: ~7000 bytes, won't fit on the hinted page -> triggers goto loop
(200, repeat('OVERFLOW', 1000));
-- Teardown
DROP TABLE IF EXISTS test_hio_overflow CASCADE;

-- --- Test Case 7 ---
-- Setup: create table and fill with COPY to trigger multi-insert page overflow
DROP TABLE IF EXISTS t_hio_overflow CASCADE;
CREATE TABLE t_hio_overflow (id int, data text);

-- Generate large data to force page boundary crossing during COPY
-- PG page size is 8KB, so we need tuples that fill a page and overflow
COPY t_hio_overflow FROM PROGRAM
    'python3 -c "
for i in range(200):
    print(str(i) + chr(9) + chr(65) * 100)
"';

SELECT count(*) FROM t_hio_overflow;

-- Teardown
DROP TABLE IF EXISTS t_hio_overflow CASCADE;

-- --- Test Case 8 ---
-- Setup: create table with varying-size tuples to force page overflow
DROP TABLE IF EXISTS t_hio_vary CASCADE;
CREATE TABLE t_hio_vary (id int, data text);

-- Use COPY with varying tuple sizes
COPY t_hio_vary FROM PROGRAM
    'python3 -c "
import sys
for i in range(50):
    # Small tuples
    print(str(i) + chr(9) + chr(66) * 10)
for i in range(50, 100):
    # Large tuples that fill up pages quickly
    print(str(i) + chr(9) + chr(67) * 500)
for i in range(100, 150):
    # Very large tuples
    print(str(i) + chr(9) + chr(68) * 1000)
"';

SELECT count(*) FROM t_hio_vary;

-- Teardown
DROP TABLE IF EXISTS t_hio_vary CASCADE;

