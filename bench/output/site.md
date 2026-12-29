Benchmark

Site projection includes page admission, anchor and link resolution,
navigation, search, and digests. Static export includes rendering,
search serialization, link validation, staged writes, and replacement.
The empty query admits and orders every record. The index build measures
admission and canonical encoding without touching the destination.
The destination is reused to measure the normal replacement path. Memory
figures are BEAM allocations reported by Benchee, not peak resident memory.

| Pages | Search records | Search bytes | Output files | Output bytes |
| ---: | ---: | ---: | ---: | ---: |
| 10 | 50 | 23182 | 19 | 41216 |
| 100 | 500 | 233112 | 109 | 392851 |
| 500 | 2500 | 1174062 | 509 | 1967950 |


## System

Benchmark suite executing on the following system:

<table style="width: 1%">
  <tr>
    <th style="width: 1%; white-space: nowrap">Operating System</th>
    <td>macOS</td>
  </tr><tr>
    <th style="white-space: nowrap">CPU Information</th>
    <td style="white-space: nowrap">Apple M5 Pro</td>
  </tr><tr>
    <th style="white-space: nowrap">Number of Available Cores</th>
    <td style="white-space: nowrap">4</td>
  </tr><tr>
    <th style="white-space: nowrap">Available Memory</th>
    <td style="white-space: nowrap">48 GB</td>
  </tr><tr>
    <th style="white-space: nowrap">Elixir Version</th>
    <td style="white-space: nowrap">1.20.4</td>
  </tr><tr>
    <th style="white-space: nowrap">Erlang Version</th>
    <td style="white-space: nowrap">29.0.4</td>
  </tr>
</table>

## Configuration

Benchmark suite executing with the following configuration:

<table style="width: 1%">
  <tr>
    <th style="width: 1%">:time</th>
    <td style="white-space: nowrap">5 s</td>
  </tr><tr>
    <th>:parallel</th>
    <td style="white-space: nowrap">1</td>
  </tr><tr>
    <th>:warmup</th>
    <td style="white-space: nowrap">2 s</td>
  </tr>
</table>

## Statistics



__Input: 10 pages__

Run Time

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Deviation</th>
    <th style="text-align: right">Median</th>
    <th style="text-align: right">99th&nbsp;%</th>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap; text-align: right">20.26 K</td>
    <td style="white-space: nowrap; text-align: right">0.0494 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;26.21%</td>
    <td style="white-space: nowrap; text-align: right">0.0481 ms</td>
    <td style="white-space: nowrap; text-align: right">0.0653 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">1.96 K</td>
    <td style="white-space: nowrap; text-align: right">0.51 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;21.91%</td>
    <td style="white-space: nowrap; text-align: right">0.49 ms</td>
    <td style="white-space: nowrap; text-align: right">0.90 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">0.170 K</td>
    <td style="white-space: nowrap; text-align: right">5.88 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;8.89%</td>
    <td style="white-space: nowrap; text-align: right">5.76 ms</td>
    <td style="white-space: nowrap; text-align: right">8.00 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">0.0635 K</td>
    <td style="white-space: nowrap; text-align: right">15.75 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;22.47%</td>
    <td style="white-space: nowrap; text-align: right">14.41 ms</td>
    <td style="white-space: nowrap; text-align: right">28.53 ms</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap;text-align: right">20.26 K</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">1.96 K</td>
    <td style="white-space: nowrap; text-align: right">10.35x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">0.170 K</td>
    <td style="white-space: nowrap; text-align: right">119.17x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">0.0635 K</td>
    <td style="white-space: nowrap; text-align: right">319.14x</td>
  </tr>

</table>



Memory Usage

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Factor</th>
  </tr>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap">0.0879 MB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap">0.93 MB</td>
    <td>10.53x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap">12.06 MB</td>
    <td>137.11x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap">9.91 MB</td>
    <td>112.64x</td>
  </tr>
</table>



__Input: 100 pages__

Run Time

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Deviation</th>
    <th style="text-align: right">Median</th>
    <th style="text-align: right">99th&nbsp;%</th>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap; text-align: right">2079.23</td>
    <td style="white-space: nowrap; text-align: right">0.48 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;13.24%</td>
    <td style="white-space: nowrap; text-align: right">0.47 ms</td>
    <td style="white-space: nowrap; text-align: right">0.61 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">158.95</td>
    <td style="white-space: nowrap; text-align: right">6.29 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;19.69%</td>
    <td style="white-space: nowrap; text-align: right">6.13 ms</td>
    <td style="white-space: nowrap; text-align: right">10.54 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">16.67</td>
    <td style="white-space: nowrap; text-align: right">59.99 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;17.03%</td>
    <td style="white-space: nowrap; text-align: right">54.79 ms</td>
    <td style="white-space: nowrap; text-align: right">90.03 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">8.04</td>
    <td style="white-space: nowrap; text-align: right">124.40 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;15.72%</td>
    <td style="white-space: nowrap; text-align: right">118.01 ms</td>
    <td style="white-space: nowrap; text-align: right">168.54 ms</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap;text-align: right">2079.23</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">158.95</td>
    <td style="white-space: nowrap; text-align: right">13.08x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">16.67</td>
    <td style="white-space: nowrap; text-align: right">124.73x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">8.04</td>
    <td style="white-space: nowrap; text-align: right">258.65x</td>
  </tr>

</table>



Memory Usage

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Factor</th>
  </tr>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap">0.86 MB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap">9.24 MB</td>
    <td>10.69x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap">120.49 MB</td>
    <td>139.41x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap">96.96 MB</td>
    <td>112.18x</td>
  </tr>
</table>



__Input: 500 pages__

Run Time

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Deviation</th>
    <th style="text-align: right">Median</th>
    <th style="text-align: right">99th&nbsp;%</th>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap; text-align: right">179.64</td>
    <td style="white-space: nowrap; text-align: right">5.57 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;28.75%</td>
    <td style="white-space: nowrap; text-align: right">5.25 ms</td>
    <td style="white-space: nowrap; text-align: right">9.68 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">25.77</td>
    <td style="white-space: nowrap; text-align: right">38.80 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;22.46%</td>
    <td style="white-space: nowrap; text-align: right">36.31 ms</td>
    <td style="white-space: nowrap; text-align: right">63.80 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">2.65</td>
    <td style="white-space: nowrap; text-align: right">376.96 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;38.40%</td>
    <td style="white-space: nowrap; text-align: right">311.62 ms</td>
    <td style="white-space: nowrap; text-align: right">677.54 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">1.44</td>
    <td style="white-space: nowrap; text-align: right">694.40 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;18.01%</td>
    <td style="white-space: nowrap; text-align: right">652.95 ms</td>
    <td style="white-space: nowrap; text-align: right">913.54 ms</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap;text-align: right">179.64</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap; text-align: right">25.77</td>
    <td style="white-space: nowrap; text-align: right">6.97x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap; text-align: right">2.65</td>
    <td style="white-space: nowrap; text-align: right">67.72x</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap; text-align: right">1.44</td>
    <td style="white-space: nowrap; text-align: right">124.74x</td>
  </tr>

</table>



Memory Usage

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">Average</th>
    <th style="text-align: right">Factor</th>
  </tr>
  <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.query/4 (empty)</td>
    <td style="white-space: nowrap">4.31 MB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SearchAdapter.JSON.build/2</td>
    <td style="white-space: nowrap">46.18 MB</td>
    <td>10.71x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">SiteProjector.project/1</td>
    <td style="white-space: nowrap">602.61 MB</td>
    <td>139.73x</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">StaticExporter.export/1</td>
    <td style="white-space: nowrap">484.07 MB</td>
    <td>112.24x</td>
  </tr>
</table>