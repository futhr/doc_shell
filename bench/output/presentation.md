Benchmark

Each input pairs a set of extracted entries with its prebuilt presentation.
Projection constructs navigation, search and content from those entries.
Validation checks the matching presentation at the same document count.
Fixture preparation runs outside the timed functions.


## System

Benchmark suite executing on the following system:

<table style="width: 1%">
  <tr>
    <th style="width: 1%; white-space: nowrap">Operating System</th>
    <td>macOS</td>
  </tr><tr>
    <th style="white-space: nowrap">CPU Information</th>
    <td style="white-space: nowrap">Apple M4 Max</td>
  </tr><tr>
    <th style="white-space: nowrap">Number of Available Cores</th>
    <td style="white-space: nowrap">16</td>
  </tr><tr>
    <th style="white-space: nowrap">Available Memory</th>
    <td style="white-space: nowrap">128 GB</td>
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



__Input: 10 entries__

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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap; text-align: right">10.03 K</td>
    <td style="white-space: nowrap; text-align: right">99.66 &micro;s</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;5.99%</td>
    <td style="white-space: nowrap; text-align: right">97.63 &micro;s</td>
    <td style="white-space: nowrap; text-align: right">121.67 &micro;s</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">7.94 K</td>
    <td style="white-space: nowrap; text-align: right">125.94 &micro;s</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;6.01%</td>
    <td style="white-space: nowrap; text-align: right">123.13 &micro;s</td>
    <td style="white-space: nowrap; text-align: right">154.59 &micro;s</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap;text-align: right">10.03 K</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">7.94 K</td>
    <td style="white-space: nowrap; text-align: right">1.26x</td>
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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap">34.12 KB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap">230.54 KB</td>
    <td>6.76x</td>
  </tr>
</table>



__Input: 100 entries__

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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap; text-align: right">995.38</td>
    <td style="white-space: nowrap; text-align: right">1.00 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;4.55%</td>
    <td style="white-space: nowrap; text-align: right">0.99 ms</td>
    <td style="white-space: nowrap; text-align: right">1.17 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">788.42</td>
    <td style="white-space: nowrap; text-align: right">1.27 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;4.05%</td>
    <td style="white-space: nowrap; text-align: right">1.26 ms</td>
    <td style="white-space: nowrap; text-align: right">1.46 ms</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap;text-align: right">995.38</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">788.42</td>
    <td style="white-space: nowrap; text-align: right">1.26x</td>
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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap">0.35 MB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap">2.27 MB</td>
    <td>6.54x</td>
  </tr>
</table>



__Input: 500 entries__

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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap; text-align: right">148.49</td>
    <td style="white-space: nowrap; text-align: right">6.73 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;26.33%</td>
    <td style="white-space: nowrap; text-align: right">6.68 ms</td>
    <td style="white-space: nowrap; text-align: right">9.42 ms</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">82.29</td>
    <td style="white-space: nowrap; text-align: right">12.15 ms</td>
    <td style="white-space: nowrap; text-align: right">&plusmn;7.36%</td>
    <td style="white-space: nowrap; text-align: right">11.64 ms</td>
    <td style="white-space: nowrap; text-align: right">13.76 ms</td>
  </tr>

</table>


Run Time Comparison

<table style="width: 1%">
  <tr>
    <th>Name</th>
    <th style="text-align: right">IPS</th>
    <th style="text-align: right">Slower</th>
  <tr>
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap;text-align: right">148.49</td>
    <td>&nbsp;</td>
  </tr>

  <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap; text-align: right">82.29</td>
    <td style="white-space: nowrap; text-align: right">1.8x</td>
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
    <td style="white-space: nowrap">StaticGenerator.project/1</td>
    <td style="white-space: nowrap">1.77 MB</td>
    <td>&nbsp;</td>
  </tr>
    <tr>
    <td style="white-space: nowrap">GraphProjector.validate/1</td>
    <td style="white-space: nowrap">11.38 MB</td>
    <td>6.42x</td>
  </tr>
</table>